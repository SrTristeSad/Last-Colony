// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef LC_GAIT_HPP
#define LC_GAIT_HPP
#include <algorithm>
#include <array>
#include <cmath>
#include <string_view>

namespace lc::actor
{
    enum Joint : unsigned
    {
        Pelvis, Spine, LeftArm, RightArm, LeftElbow, RightElbow,
        LeftThigh, RightThigh, LeftKnee, RightKnee, LeftFoot, RightFoot, Count
    };
    // Exact COLLADA node names, shared by the native binder and asset probe.
    inline constexpr std::array<std::string_view, Count> jointNames = {
        "Bip01", "Bip01_Spine", "Bip01_L_UpperArm", "Bip01_R_UpperArm",
        "Bip01_L_Forearm", "Bip01_R_Forearm", "Bip01_L_Thigh", "Bip01_R_Thigh",
        "Bip01_L_Calf", "Bip01_R_Calf", "Bip01_L_Foot", "Bip01_R_Foot"
    };
    constexpr bool presentInFirstPerson(Joint joint) { return joint < LeftThigh; }

    struct Pose
    {
        std::array<double, Count> pitch{};
        double bob{}; // metres, visual only
    };

    // Measured-distance locomotion. Never supplies root motion to the engine.
    class Gait
    {
        static constexpr double pi=3.14159265358979323846;
        double mPhase{}, mIdleTime{}, mSpeed{}, mWeight{};

    public:
        void reset() { *this=Gait{}; }
        double speed() const { return mSpeed; }
        double phase() const { return mPhase; }

        Pose advance(double distance, double seconds, bool firstPerson=false)
        {
            if(std::isfinite(seconds)&&seconds>0)
            {
                // Ignore teleports/stale frames, rather than advance an entire gait cycle.
                if(!std::isfinite(distance)||distance<0||distance>5||seconds>.5||distance/seconds>15)
                    reset();
                else
                {
                    const double blend=1-std::exp(-seconds*12);
                    mSpeed+=(distance/seconds-mSpeed)*blend;
                    const double weight=std::clamp((mSpeed-.06)/.65,0.,1.);
                    mWeight+=(weight-mWeight)*blend;
                    const double run=std::clamp((mSpeed-1.8)/2.1,0.,1.);
                    const double stride=.95+.75*run;
                    mPhase=std::fmod(mPhase+2*pi*distance/stride,2*pi);
                    mIdleTime=std::fmod(mIdleTime+seconds,4.);
                }
            }
            return sample(firstPerson);
        }
        Pose sample(bool firstPerson=false) const
        {
            Pose p;
            const double run=std::clamp((mSpeed-1.8)/2.1,0.,1.);
            const double w=mWeight;
            const double swing=std::sin(mPhase);
            const double breathing=std::sin(mIdleTime*pi/2);
            p.pitch[Spine]=.04*breathing*(1-w)-.11*run*w;
            const double armSwing=(.27+.28*run)*w;
            p.pitch[LeftArm]=-armSwing*swing;
            p.pitch[RightArm]=armSwing*swing;
            p.pitch[LeftElbow]=.10+(.08+.52*run)*w*(.5+.5*swing);
            p.pitch[RightElbow]=.10+(.08+.52*run)*w*(.5-.5*swing);
            p.pitch[LeftThigh]=(.32+.28*run)*w*swing;
            p.pitch[RightThigh]=-p.pitch[LeftThigh];
            p.pitch[LeftKnee]=-(.38+.45*run)*w*std::max(0.,-swing);
            p.pitch[RightKnee]=-(.38+.45*run)*w*std::max(0.,swing);
            p.pitch[LeftFoot]=-.12*w*swing;
            p.pitch[RightFoot]=.12*w*swing;
            p.bob=(.015+.025*run)*w*(1-std::cos(2*mPhase))/2
                +.006*breathing*(1-w);
            if(firstPerson)
            {
                // Forward relaxed hands and reduced motion for the camera view.
                p.pitch[Spine]=0;
                p.pitch[LeftArm]=.88+p.pitch[LeftArm]*.15;
                p.pitch[RightArm]=.88+p.pitch[RightArm]*.15;
                p.pitch[LeftElbow]=.32+p.pitch[LeftElbow]*.15;
                p.pitch[RightElbow]=.32+p.pitch[RightElbow]*.15;
                p.bob*=.25;
            }
            return p;
        }
    };
}
#endif
