// SPDX-License-Identifier: GPL-3.0-or-later
// Independent asset diagnostic using the same OSG DAE stream reader and
// Bullet triangle extraction approach as OpenMW's BulletShapeManager.
// It deliberately does not launch or replace the OpenMW engine.
#include <algorithm>
#include <array>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <map>
#include <memory>
#include <vector>
#include <stdexcept>
#include <string>

#include <osg/Drawable>
#include <osg/Group>
#include <osg/Geometry>
#include <osg/MatrixTransform>
#include <osg/NodeVisitor>
#include <osg/Transform>
#include <osg/TriangleFunctor>
#include <osgDB/Options>
#include <osgDB/Registry>
#include <btBulletCollisionCommon.h>
#include "daestream.hpp"
#include "lastcolonygait.hpp"

namespace fs=std::filesystem;
constexpr double units=69.99125109;
void require(bool value,const std::string& message)
{
    if(!value) throw std::runtime_error(message);
}
void near(double value,double expected,const std::string& label)
{
    if(!std::isfinite(value)||std::abs(value-expected)>.015)
        throw std::runtime_error(label+": expected "+std::to_string(expected)+
                                 "m, got "+std::to_string(value)+"m");
}

osg::ref_ptr<osg::Node> load(const fs::path& file)
{
    auto* reader=osgDB::Registry::instance()->getReaderWriterForExtension("dae");
    require(reader!=nullptr,"OSG COLLADA plugin not installed");
    std::ifstream stream(file,std::ios::binary);
    require(bool(stream),"Cannot read "+file.string());
    osg::ref_ptr<osgDB::Options> options=new osgDB::Options;
    options->setOptionString("daeUseSequencedTextureUnits");
    auto result=Resource::readColladaStream(*reader,stream,options.get());
    require(result.success(),"DAE stream reader rejected "+file.string()+": "+result.message());
    osg::ref_ptr<osg::Node> root=result.getNode();
    require(root.valid(),"No scene node for "+file.string());
    return root;
}

// Collect named nodes as well as named MatrixTransforms, not just XML ids.
struct Names : osg::NodeVisitor
{
    std::map<std::string,osg::Node*> nodes;
    std::map<std::string,osg::MatrixTransform*> joints;
    Names():NodeVisitor(TRAVERSE_ALL_CHILDREN) {}
    void remember(osg::Node& n)
    {
        if(!n.getName().empty()) nodes.emplace(n.getName(),&n);
        traverse(n);
    }
    void apply(osg::Node& n) override { remember(n); }
    void apply(osg::Group& n) override { remember(n); }
    void apply(osg::MatrixTransform& n) override
    {
        joints.emplace(n.getName(),&n);
        remember(n);
    }
    osg::MatrixTransform* joint(std::string_view name) const
    {
        const auto it=joints.find(std::string(name));
        return it==joints.end()?nullptr:it->second;
    }
};

struct NormalCheck : osg::NodeVisitor
{
    std::size_t geometries{};
    NormalCheck():NodeVisitor(TRAVERSE_ALL_CHILDREN) {}
    void apply(osg::Drawable& drawable) override
    {
        auto* geometry=drawable.asGeometry();
        if(!geometry) return;
        ++geometries;
        const auto* normals=dynamic_cast<const osg::Vec3Array*>(geometry->getNormalArray());
        require(normals&&!normals->empty(),"Missing imported vertex normals");
        for(const auto& normal:*normals)
            require(std::isfinite(normal.length())&&std::abs(normal.length()-1)<.002,
                    "Imported normal is not a unit direction");
    }
};

struct TriangleSink
{
    btTriangleMesh* mesh{};
    osg::Matrixf transform;
    static btVector3 bt(const osg::Vec3& p) { return {p.x(),p.y(),p.z()}; }
    void operator()(const osg::Vec3& a,const osg::Vec3& b,const osg::Vec3& c,bool=false)
    {
        mesh->addTriangle(bt(transform.preMult(a)),bt(transform.preMult(b)),
                          bt(transform.preMult(c)));
    }
};

struct Triangles : osg::NodeVisitor
{
    btTriangleMesh mesh;
    Triangles():NodeVisitor(TRAVERSE_ALL_CHILDREN)
    {
        setTraversalMask(0xffffffff);
        setNodeMaskOverride(0xffffffff);
    }
    void apply(osg::Drawable& drawable) override
    {
        osg::TriangleFunctor<TriangleSink> sink;
        sink.mesh=&mesh;
        sink.transform=osg::computeLocalToWorld(getNodePath());
        drawable.accept(sink);
    }
};

void bounds(osg::Node& node,const std::array<double,3>& low,
            const std::array<double,3>& high,const std::string& label)
{
    Triangles triangles;
    node.accept(triangles);
    require(triangles.mesh.getNumTriangles()>0,label+": no collision triangles");
    btBvhTriangleMeshShape shape(&triangles.mesh,true);
    const auto a=shape.getLocalAabbMin();
    const auto b=shape.getLocalAabbMax();
    for(int i=0;i<3;++i)
    {
        near(a[i]/units,low[i],label+" minimum "+std::to_string(i));
        near(b[i]/units,high[i],label+" maximum "+std::to_string(i));
    }
    std::cout<<label<<": "<<triangles.mesh.getNumTriangles()<<" triangles, metric bounds OK\n";
}

void actor(osg::Node& root,bool first)
{
    Names names;
    root.accept(names);
    // Print the actual imported names even if a later assertion fails.
    for(const auto& [name,node]:names.joints)
        std::cout<<"Imported transform: "<<name<<"\n";
    for(std::size_t i=0;i<lc::actor::jointNames.size();++i)
    {
        const auto name=lc::actor::jointNames[i];
        const bool expected=!first||lc::actor::presentInFirstPerson(static_cast<lc::actor::Joint>(i));
        require((names.joint(name)!=nullptr)==expected,
                "Unexpected or missing movable joint: "+std::string(name));
    }
    require(names.joint("Head")!=nullptr,"Missing native Head transform");
    auto* camera=names.joint("Camera");
    require(camera!=nullptr,"Missing camera transform");
    const auto paths=camera->getParentalNodePaths();
    require(!paths.empty(),"Camera has no scene path");
    const auto position=osg::computeLocalToWorld(paths.front()).getTrans();
    near(position.x()/units,0,"camera X");
    near(position.y()/units,.035,"camera Y");
    near(position.z()/units,1.675,"camera Z");
    const auto collision=names.nodes.find("Collision");
    if(first)
        require(collision==names.nodes.end(),"Unexpected first-person collision node");
    else
    {
        require(collision!=names.nodes.end(),"Missing Collision node");
        // OpenMW extracts triangles starting at this subtree even when hidden.
        collision->second->setNodeMask(0);
        bounds(*collision->second,{-.32,-.32,0},{.32,.32,1.8},"actor collider");
    }
    // Verify the actual loaded hierarchy moves a child when its parent
    // pivot rotates, then restore the bind pose.
    auto* shoulder=names.joint("Bip01_L_UpperArm");
    auto* hand=names.joint("Bip01_L_Hand");
    require(shoulder&&hand,"Missing shoulder or hand transform");
    const auto handPosition=[&] {
        return osg::computeLocalToWorld(hand->getParentalNodePaths().front()).getTrans();
    };
    const auto before=handPosition();
    const auto rest=shoulder->getMatrix();
    shoulder->setMatrix(osg::Matrix::rotate(.5,1.,0.,0.)*rest);
    const auto after=handPosition();
    require((after-before).length()/units>.1,"Arm hierarchy did not move with pivot");
    shoulder->setMatrix(rest);
    require((handPosition()-before).length()/units<.001,"Restoring pivot did not restore hand");
    std::cout<<(first?"First":"Third")<<"-person model: named joints, camera and pivot motion OK\n";
}

// Validate the settled pose on the imported rigid skeleton. This verifies
// visual transforms, not Bullet collision or corpse activation.
void corpsePose(osg::Node& root)
{
    Names names;
    root.accept(names);
    auto* pelvis=names.joint("Bip01");
    auto* head=names.joint("Head");
    auto* foot=names.joint("Bip01_R_Foot");
    require(pelvis&&head&&foot,"Missing corpse joints");
    const auto rest=pelvis->getMatrix();
    lc::actor::Collapse collapse;
    collapse.advance(1.);
    auto pose=collapse.apply(lc::actor::Pose{});
    auto matrix=osg::Matrix::rotate(pose.pitch[lc::actor::Pelvis],1.,0.,0.)*rest;
    matrix.setTrans(matrix.getTrans()+osg::Vec3d(0.,0.,pose.bob*units));
    pelvis->setMatrix(matrix);
    const auto h=osg::computeLocalToWorld(head->getParentalNodePaths().front()).getTrans();
    const auto f=osg::computeLocalToWorld(foot->getParentalNodePaths().front()).getTrans();
    require(std::abs(h.z()-f.z())/units<.02,"Corpse did not become horizontal");
    require(std::abs(h.y()-f.y())/units>1.2,"Corpse length was lost");
    near(h.z()/units,lc::actor::Collapse::restingHeight,"corpse pelvis height");
    pelvis->setMatrix(rest);
}

// Validate held geometry attaches under the same actual loaded right-hand
// transform used by the runtime, follows the gesture, and can be removed.
void heldWeapon(osg::Node& root,const fs::path& model)
{
    Names names;
    root.accept(names);
    auto* hand=names.joint("Bip01_R_Hand");
    auto* shoulder=names.joint("Bip01_R_UpperArm");
    require(hand&&shoulder,"Missing right-hand attachment hierarchy");
    auto weapon=load(model);
    const auto children=hand->getNumChildren();
    hand->addChild(weapon.get());
    require(hand->getNumChildren()==children+1&&weapon->getNumParents()==1,"Held model attach failed");
    const auto position=[&] {
        return osg::computeLocalToWorld(weapon->getParentalNodePaths().front()).getTrans();
    };
    const auto before=position();
    const auto rest=shoulder->getMatrix();
    lc::actor::Gesture gesture;
    require(gesture.start("axe"),"Gesture failed");
    gesture.advance(.19);
    const auto pose=gesture.apply(lc::actor::Pose{},false);
    shoulder->setMatrix(osg::Matrix::rotate(pose.pitch[lc::actor::RightArm],1.,0.,0.)*rest);
    require((position()-before).length()/units>.15,"Held mesh did not follow animated arm");
    shoulder->setMatrix(rest);
    require((position()-before).length()/units<.001,"Held mesh failed to restore");
    hand->removeChild(weapon.get());
    require(hand->getNumChildren()==children&&weapon->getNumParents()==0,"Held model detach failed");
    std::cout<<"Held weapon hierarchy: "<<model.filename().string()<<" OK\n";
}

// Build a real Bullet collision world from actual TES3 static placements.
// The independent fixture exporter rejects unsupported rotations and refs.
class CollisionScene
{
    struct Static
    {
        std::string id;
        Triangles triangles;
        std::unique_ptr<btBvhTriangleMeshShape> shape;
        btCollisionObject object;
    };
    // Keep shapes and triangle buffers alive until after the world is gone.
    std::vector<std::unique_ptr<Static>> mStatics;
    btDefaultCollisionConfiguration mConfig;
    btCollisionDispatcher mDispatcher{&mConfig};
    btDbvtBroadphase mBroadphase;
    btCollisionWorld mWorld{&mDispatcher,&mBroadphase,&mConfig};

    static btVector3 metric(double x,double y,double z)
    {
        return {btScalar(x*units),btScalar(y*units),btScalar(z*units)};
    }
    static btTransform transform(const btVector3& p)
    {
        btTransform t;
        t.setIdentity();
        t.setOrigin(p);
        return t;
    }

public:
    ~CollisionScene()
    {
        for(auto& s:mStatics) mWorld.removeCollisionObject(&s->object);
    }

    void read(const fs::path& data)
    {
        std::ifstream in(data/"lastcolony-statics.lcs");
        std::string magic;
        int version{};
        std::size_t count{};
        require(bool(in>>magic>>version>>count)&&magic=="LCSTATIC"&&version==1
                &&count>0&&count<10000,"Invalid static placement manifest");
        mStatics.reserve(count);
        for(std::size_t i=0;i<count;++i)
        {
            std::string id,path;
            double x{},y{},z{};
            require(bool(in>>id>>path>>x>>y>>z),"Truncated static placement");
            require(std::isfinite(x)&&std::isfinite(y)&&std::isfinite(z),"Nonfinite placement");
            auto s=std::make_unique<Static>();
            s->id=id;
            auto node=load(data/"meshes"/path);
            node->accept(s->triangles);
            require(s->triangles.mesh.getNumTriangles()>0,"Empty static: "+id);
            s->shape=std::make_unique<btBvhTriangleMeshShape>(&s->triangles.mesh,true);
            s->object.setCollisionShape(s->shape.get());
            s->object.setWorldTransform(transform(btVector3(btScalar(x),btScalar(y),btScalar(z))));
            s->object.setCollisionFlags(btCollisionObject::CF_STATIC_OBJECT);
            s->object.setUserPointer(&s->id);
            mStatics.push_back(std::move(s));
            mWorld.addCollisionObject(&mStatics.back()->object);
        }
        std::string extra;
        require(!(in>>extra),"Trailing static placement data");
        std::cout<<"Collision world: "<<count<<" placed statics\n";
    }

    void surface(double x,double y,double from,double to,double expected,const std::string& id)
    {
        const auto a=metric(x,y,from);
        const auto b=metric(x,y,to);
        btCollisionWorld::ClosestRayResultCallback hit(a,b);
        mWorld.rayTest(a,b,hit);
        require(hit.hasHit(),"Missing surface: "+id);
        auto* actual=static_cast<const std::string*>(hit.m_collisionObject->getUserPointer());
        require(actual&&*actual==id,"Unexpected ray hit for "+id+": "+(actual?*actual:"unknown"));
        near(hit.m_hitPointWorld.z()/units,expected,id+" surface Z");
        std::cout<<"Surface OK: "<<id<<"\n";
    }

    void passage(double x1,double y1,double x2,double y2,bool blocked,const std::string& label)
    {
        // Radius and total height match the original survivor collider.
        // Feet are held 0.12m above datum to isolate horizontal clearance
        // from ground contact/step handling, which needs the real engine.
        btCapsuleShapeZ capsule(btScalar(.32*units),btScalar(1.16*units));
        const auto a=metric(x1,y1,1.02);
        const auto b=metric(x2,y2,1.02);
        btCollisionWorld::ClosestConvexResultCallback hit(a,b);
        mWorld.convexSweepTest(&capsule,transform(a),transform(b),hit);
        if(hit.hasHit()!=blocked)
        {
            const auto* id=hit.hasHit()
                ?static_cast<const std::string*>(hit.m_hitCollisionObject->getUserPointer()):nullptr;
            throw std::runtime_error(label+": "+(id?"unexpected obstacle "+*id:"missing obstacle"));
        }
        std::cout<<"Capsule "<<(blocked?"blocked":"clear")<<": "<<label<<"\n";
    }
};

void neighborhood(const fs::path& data)
{
    CollisionScene scene;
    scene.read(data);
    scene.surface(18,2,1,-1,0,"lc_d_road_0_0_0");
    scene.surface(18,5,1,-1,.04,"lc_demo_walk_south_inner");
    for(const auto& house:std::array<std::pair<std::string,double>,2>{{{"house_a",14},{"house_b",34}}})
    {
        const auto& label=house.first;
        const auto x=house.second;
        const auto prefix="lc_demo_"+label+"_";
        scene.surface(x+3.95,12.5,.5,-.5,.05,prefix+"floor");
        scene.surface(x+1.7,14.6,1.8,0,.83,prefix+"table_top");
        scene.passage(x+3.95,8,x+3.95,12.5,false,label+" open doorway");
        scene.passage(x+.42,8,x+.42,12.5,true,label+" solid wall");
        scene.passage(x+1.55,8,x+1.55,12.5,true,label+" window sill");
        scene.passage(x+3.6,14.1,x+5.6,14.1,true,label+" interior partition");
    }
    scene.passage(18,-5,18,8,false,"road and sidewalks");
    std::cout<<"Neighborhood collision and clearance checks passed\n";
}

int main(int argc,char** argv)
{
    if(argc!=2)
    {
        std::cerr<<"Usage: lc_asset_probe generated-data-directory\n";
        return 2;
    }
    try
    {
        const fs::path root=fs::path(argv[1])/"meshes"/"lastcolony";
        std::size_t count=0;
        for(const auto& e:fs::recursive_directory_iterator(root))
        {
            if(!e.is_regular_file()||e.path().extension()!=".dae") continue;
            auto node=load(e.path());
            NormalCheck normals;
            node->accept(normals);
            require(normals.geometries>0,"No geometry for normal validation");
            Triangles triangles;
            node->accept(triangles);
            require(triangles.mesh.getNumTriangles()>0,"Empty mesh: "+e.path().string());
            ++count;
            std::cout<<"Loaded "<<e.path().filename().string()<<": "
                     <<triangles.mesh.getNumTriangles()<<" triangles; normals OK\n";
        }
        require(count>=70,"Expected original neighborhood assets");
        auto road=load(root/"donor"/"lc_d_road_0_0_0.dae");
        bounds(*road,{0,0,-.12},{52,8,0},"road");
        auto ground=load(root/"donor"/"lc_d_floor_0_0_0.dae");
        bounds(*ground,{0,0,0},{84,84,.23},"ground");
        auto roof=load(root/"demo"/"lc_demo_house_a_roof_left.dae");
        bounds(*roof,{-.25,-.25,0},{4,6.25,1.82},"pitched roof");
        auto sidewalk=load(root/"demo"/"lc_demo_walk_south_inner.dae");
        bounds(*sidewalk,{0,0,0},{52,2,.16},"sidewalk");
        actor(*load(root/"actors"/"survivor.dae"),false);
        actor(*load(root/"actors"/"survivor-first.dae"),true);
        for(const auto* name: {"infected-wanderer.dae","infected-alert.dae","infected-heavy.dae"})
            actor(*load(root/"actors"/name),false);
        corpsePose(*load(root/"actors"/"infected-wanderer.dae"));
        heldWeapon(*load(root/"actors"/"survivor-first.dae"),root/"art"/"knife-held.dae");
        heldWeapon(*load(root/"actors"/"survivor.dae"),root/"art"/"axe-held.dae");
        // Alternate small and large XML files to exercise the same DOM
        // allocation pattern that previously failed after the actor loads.
        for (int i=0;i<8;++i)
        {
            require(load(root/"actors"/"survivor.dae").valid(),"Repeated actor read failed");
            require(load(root/"donor"/"lc_d_floor_0_0_0.dae").valid(),"Repeated floor read failed");
        }
        std::cout<<"Repeated COLLADA stream loading OK\n";
        neighborhood(fs::path(argv[1]));
        std::cout<<"Native asset probe passed: "<<count<<" meshes\n";
        return 0;
    }
    catch(const std::exception& e)
    {
        std::cerr<<"Native asset probe failed: "<<e.what()<<"\n";
        return 1;
    }
}
