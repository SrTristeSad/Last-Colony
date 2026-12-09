// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef LC_OPENMW_TRAFFIC_PREVIEW_H
#define LC_OPENMW_TRAFFIC_PREVIEW_H
#include <filesystem>
#include <vector>
#include <osg/Group>
#include <osg/MatrixTransform>
#include <osg/Vec3>
#include <osg/ref_ptr>
#include "traffic.hpp"

namespace MWWorld
{
    // Visual development adapter only. No world references, persistence or Bullet bodies.
    class LastColonyTrafficPreview
    {
        osg::ref_ptr<osg::Group> mParent;
        osg::ref_ptr<osg::Group> mRoot;
        lc::traffic::Graph mGraph;
        std::vector<lc::traffic::Vehicle> mVehicles;
        std::vector<osg::ref_ptr<osg::MatrixTransform>> mNodes;
        double mSpawnTimer{};
        bool mSmokeTest{}, mSmokeReady{}, mSmokeMoved{};
        double mSmokeElapsed{};
        osg::Vec3f mSmokeOrigin;
        void syncNodes();

    public:
        LastColonyTrafficPreview(osg::Group& parent, const std::filesystem::path& graph);
        ~LastColonyTrafficPreview();
        LastColonyTrafficPreview(const LastColonyTrafficPreview&) = delete;
        LastColonyTrafficPreview& operator=(const LastColonyTrafficPreview&) = delete;
        void reset();
        void update(const osg::Vec3f& playerPosition, float seconds);
    };
}
#endif
