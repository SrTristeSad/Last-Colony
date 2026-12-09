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

    // Visual-only collapse. Native health, death, collision and inventory
    // remain authoritative; there is no replacement corpse object.
    class Collapse
    {
        double mProgress{};
    public:
        static constexpr double duration=.8;
        static constexpr double standingHeight=.94;
        static constexpr double restingHeight=.24;
        void reset() { mProgress=0.; }
        bool finished() const { return mProgress>=1.; }
        double progress() const { return mProgress; }
        void advance(double seconds,bool alreadyFinished=false)
        {
            if(alreadyFinished) mProgress=1.;
            else if(std::isfinite(seconds)&&seconds>0.)
                mProgress=std::min(1.,mProgress+seconds/duration);
        }
        Pose apply(Pose standing) const
        {
            const double t=mProgress*mProgress*(3.-2.*mProgress);
            for(auto& angle:standing.pitch) angle*=1.-t;
            // Backward fall around the existing pelvis pivot, lowered
            // continuously so the final rigid body lies above the floor.
            standing.pitch[Pelvis]=1.5707963267948966*t;
            standing.pitch[LeftArm]-=.16*t;
            standing.pitch[RightArm]+=.20*t;
            standing.pitch[LeftElbow]+=.12*t;
            standing.pitch[RightElbow]+=.18*t;
            standing.bob=standing.bob*(1.-t)+(restingHeight-standingHeight)*t;
            return standing;
        }
    };

    // Upper-body one-shot gestures layered over locomotion. No root motion.
    class Gesture
    {
        enum class Kind { None, Knife, Axe, Bite, Shot, Reload };
        Kind mKind{Kind::None};
        double mTime{};
        double duration() const
        {
            switch (mKind)
            {
                case Kind::Knife: return .58;
                case Kind::Axe: return .95;
                case Kind::Bite: return .85;
                case Kind::Shot: return .24;
                case Kind::Reload: return 1.4;
                default: return 0.;
            }
        }
        static double smooth(double t)
        {
            t=std::clamp(t,0.,1.);
            return t*t*(3.-2.*t);
        }
    public:
        void reset() { *this=Gesture{}; }
        bool start(std::string_view name)
        {
            Kind kind=Kind::None;
            if(name=="knife") kind=Kind::Knife;
            else if(name=="axe") kind=Kind::Axe;
            else if(name=="bite") kind=Kind::Bite;
            else if(name=="shot") kind=Kind::Shot;
            else if(name=="reload") kind=Kind::Reload;
            if(kind==Kind::None) return false;
            mKind=kind;
            mTime=0.;
            return true;
        }
        bool active() const { return mKind!=Kind::None; }
        void advance(double seconds)
        {
            if(!active()||!std::isfinite(seconds)||seconds<=0.) return;
            mTime+=seconds;
            if(mTime>=duration()) reset();
        }
        Pose apply(Pose p,bool firstPerson) const
        {
            if(!active()) return p;
            if(mKind==Kind::Shot || mKind==Kind::Reload)
            {
                // Stylized upper-body feedback only.
                const double weight=std::sin(3.14159265358979323846*
                    std::clamp(mTime/duration(),0.,1.));
                const bool shot=mKind==Kind::Shot;
                p.pitch[RightArm]+=(shot?.20:-.45)*weight;
                p.pitch[RightElbow]+=(shot?.13:.45)*weight;
                p.pitch[LeftArm]+=(shot?.04:.35)*weight;
                p.pitch[LeftElbow]+=(shot?.04:.38)*weight;
                return p;
            }
            const double impact=mKind==Kind::Knife?.18:(mKind==Kind::Axe?.32:.45);
            const double ready=impact*.60;
            const double weight=mTime<ready?smooth(mTime/ready):
                (mTime<=impact?1.:1.-smooth((mTime-impact)/(duration()-impact)));
            const double stroke=smooth((mTime-ready)/(impact-ready));
            auto blend=[&](Joint j,double angle) { p.pitch[j]+=(angle-p.pitch[j])*weight; };
            if(mKind==Kind::Bite)
            {
                blend(LeftArm,.95+stroke*.4);
                blend(RightArm,.95+stroke*.4);
                blend(LeftElbow,.35);
                blend(RightElbow,.35);
                if(!firstPerson) blend(Spine,-.18*stroke);
            }
            else
            {
                const bool axe=mKind==Kind::Axe;
                blend(RightArm,(axe?2.30:1.75)-(axe?1.65:1.05)*stroke);
                blend(RightElbow,.75-.50*stroke);
                blend(LeftArm,.65+.20*stroke);
                blend(LeftElbow,.42);
                if(!firstPerson) blend(Spine,-.13*stroke);
            }
            return p;
        }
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
