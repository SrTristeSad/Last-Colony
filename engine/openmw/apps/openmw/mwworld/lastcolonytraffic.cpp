// SPDX-License-Identifier: GPL-3.0-or-later
#include "lastcolonytraffic.hpp"
#include <algorithm>
#include <cstdlib>
#include <components/debug/debuglog.hpp>
#include <fstream>
#include <stdexcept>
#include <utility>
#include <osg/Geode>
#include <osg/ShapeDrawable>
#include <osg/StateSet>
#include <components/misc/constants.hpp>
#include "../mwrender/vismask.hpp"

namespace MWWorld
{
    namespace
    {
        constexpr float units = Constants::UnitsPerMeter;
        osg::Vec3 metres(float x, float y, float z)
        {
            return osg::Vec3(x*units, y*units, z*units);
        }
        void addShape(osg::Geode& node, osg::Shape* shape, const osg::Vec4& color)
        {
            osg::ref_ptr<osg::ShapeDrawable> drawable = new osg::ShapeDrawable(shape);
            drawable->setColor(color);
            node.addDrawable(drawable.get());
        }
        osg::ref_ptr<osg::MatrixTransform> makeCar(std::size_t index)
        {
            osg::ref_ptr<osg::MatrixTransform> transform = new osg::MatrixTransform;
            transform->setDataVariance(osg::Object::DYNAMIC);
            osg::ref_ptr<osg::Geode> model = new osg::Geode;
            // A small original placeholder assembled in the native scene graph.
            // Local +X is forward, +Z is up; dimensions are in metres.
            const osg::Vec4 paints[] = {{.75f,.17f,.12f,1.f}, {.17f,.35f,.68f,1.f},
                {.82f,.73f,.38f,1.f}, {.35f,.55f,.35f,1.f}};
            const auto paint = paints[index%4];
            addShape(*model, new osg::Box(metres(0,0,.58f),4.2f*units,1.8f*units,.65f*units),paint);
            addShape(*model, new osg::Box(metres(-.25f,0,1.1f),2.f*units,1.55f*units,.55f*units),
                osg::Vec4(.22f,.36f,.43f,1.f));
            addShape(*model, new osg::Box(metres(-.25f,0,1.42f),1.9f*units,1.57f*units,.08f*units),paint);
            for(float x : {-1.32f,1.32f})
                for(float y : {-.88f,.88f})
                {
                    auto* wheel = new osg::Cylinder(metres(x,y,.33f),.33f*units,.22f*units);
                    wheel->setRotation(osg::Quat(1.57079632679,osg::Vec3(1,0,0)));
                    addShape(*model,wheel,osg::Vec4(.09f,.09f,.10f,1.f));
                }
            for(float y : {-.57f,.57f})
            {
                addShape(*model,new osg::Box(metres(2.105f,y,.65f),.04f*units,.35f*units,.18f*units),
                    osg::Vec4(.95f,.91f,.72f,1.f));
                addShape(*model,new osg::Box(metres(-2.105f,y,.65f),.04f*units,.35f*units,.18f*units),
                    osg::Vec4(.78f,.09f,.06f,1.f));
            }
            // Debug shapes do not depend on any external texture/material.
            model->getOrCreateStateSet()->setMode(GL_LIGHTING,osg::StateAttribute::OFF);
            transform->addChild(model.get());
            return transform;
        }
    }

    LastColonyTrafficPreview::LastColonyTrafficPreview(osg::Group& parent,
        const std::filesystem::path& path)
        : mParent(&parent), mRoot(new osg::Group)
    {
        mSmokeTest = std::getenv("LC_SMOKE_TEST") != nullptr;
        std::ifstream input(path);
        if (!input) throw std::runtime_error("Cannot open traffic graph");
        mGraph=lc::traffic::Graph::load(input);
        if (mGraph.edges.empty()) throw std::runtime_error("Traffic graph has no roads");
        mRoot->setName("Last Colony traffic preview");
        mRoot->setNodeMask(MWRender::Mask_Object);
        mParent->addChild(mRoot.get());
    }

    LastColonyTrafficPreview::~LastColonyTrafficPreview()
    {
        mParent->removeChild(mRoot.get());
    }

    void LastColonyTrafficPreview::reset()
    {
        if(!mNodes.empty()) mRoot->removeChildren(0,mRoot->getNumChildren());
        mNodes.clear();
        mVehicles.clear();
        mSpawnTimer=0;
        mSmokeElapsed=0;
        mSmokeReady=false;
        mSmokeMoved=false;
    }

    void LastColonyTrafficPreview::syncNodes()
    {
        while(mNodes.size()<mVehicles.size())
        {
            auto node=makeCar(mNodes.size());
            mRoot->addChild(node.get());
            mNodes.push_back(std::move(node));
        }
        for(std::size_t i=0;i<mVehicles.size();++i)
        {
            const auto& v=mVehicles[i];
            const auto p=lc::traffic::pose(lc::traffic::edgeById(mGraph,v.edge),v);
            mNodes[i]->setMatrix(osg::Matrix::rotate(p.yaw,0.,0.,1.)
                * osg::Matrix::translate(p.position.x*units,p.position.y*units,p.position.z*units));
        }
    }

    void LastColonyTrafficPreview::update(const osg::Vec3f& playerPosition,float seconds)
    {
        if(!std::isfinite(seconds)||seconds<=0) return;
        const double dt=std::min(.25,static_cast<double>(seconds));
        mSpawnTimer-=dt;
        if(mSpawnTimer<=0)
        {
            mSpawnTimer=1;
            lc::traffic::SpawnPolicy policy;
            policy.radius=120;policy.maxCars=4;policy.maxSpawn=1;
            const lc::traffic::Vec3 player{playerPosition.x()/units,playerPosition.y()/units,playerPosition.z()/units};
            // This opt-in visual test intentionally allows visible spawning.
            // The player is still treated as an occupied spawn location.
            auto fresh=lc::traffic::planSpawns(mGraph,player,policy,mVehicles,{player},[](auto){return false;});
            mVehicles.insert(mVehicles.end(),fresh.begin(),fresh.end());
        }
        lc::traffic::advanceTraffic(mGraph,mVehicles,dt);
        syncNodes();
        if (mSmokeTest)
        {
            mSmokeElapsed += dt;
            if (!mSmokeReady && mSmokeElapsed >= 1. && !mVehicles.empty())
            {
                mSmokeOrigin = playerPosition;
                mSmokeReady = true;
                Log(Debug::Info) << "LC_SMOKE_READY cars=" << mVehicles.size();
            }
            if (mSmokeReady && !mSmokeMoved)
            {
                const auto d = playerPosition - mSmokeOrigin;
                if (std::hypot(d.x(), d.y()) / units >= .5)
                {
                    mSmokeMoved = true;
                    Log(Debug::Info) << "LC_SMOKE_MOVED distance_m=" << std::hypot(d.x(), d.y()) / units;
                }
            }
        }
    }
}
