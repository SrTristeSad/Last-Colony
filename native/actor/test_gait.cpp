// SPDX-License-Identifier: GPL-3.0-or-later
#include "lastcolonygait.hpp"
#include <iostream>
#include <stdexcept>
using namespace lc::actor;
void check(bool ok,const char* msg) { if(!ok) throw std::runtime_error(msg); }
int main()
{
    Gait g;
    auto idle=g.sample();
    check(idle.pitch[LeftThigh]==0&&idle.pitch[RightThigh]==0,"idle legs");
    Pose walk;
    for(int i=0;i<60;++i) walk=g.advance(.025,.02);
    check(std::abs(g.speed()-1.25)<.01,"measured walk speed");
    check(std::abs(walk.pitch[LeftThigh]+walk.pitch[RightThigh])<1e-12,"opposed legs");
    check(std::abs(walk.pitch[LeftArm]+walk.pitch[RightArm])<1e-12,"opposed arms");
    check(std::abs(walk.pitch[LeftThigh])>.01,"walk pose");
    auto phase=g.phase();
    g.advance(0,0);
    check(g.phase()==phase,"pause");
    double maxRun=0;
    for(int i=0;i<120;++i)
    {
        auto p=g.advance(.08,.02);
        maxRun=std::max(maxRun,std::abs(p.pitch[LeftThigh]));
        for(auto a:p.pitch) check(std::isfinite(a),"finite joint");
    }
    check(maxRun>.5&&g.speed()>3.9,"running amplitude");
    auto first=g.sample(true);
    check(first.pitch[LeftArm]>.75&&first.pitch[RightArm]>.75,"first person arms forward");
    check(std::abs(first.bob)<=std::abs(g.sample().bob)*.25+1e-12,"first person bob");
    for(int i=0;i<100;++i) g.advance(0,.02);
    check(std::abs(g.sample().pitch[LeftThigh])<1e-5,"stop blend");
    g.advance(100,.02);
    check(g.phase()==0&&g.speed()==0,"teleport reset");
    g.advance(-1,.02);
    check(g.speed()==0,"invalid distance");
    Gesture gesture;
    const auto base=g.sample(true);
    check(!gesture.start("invalid")&&!gesture.active(),"invalid gesture");
    check(gesture.start("knife"),"knife gesture");
    gesture.advance(.11);
    auto ready=gesture.apply(base,true);
    check(ready.pitch[RightArm]>base.pitch[RightArm]+.5,"knife anticipation");
    gesture.advance(.07);
    auto impact=gesture.apply(base,true);
    check(impact.pitch[RightArm]<ready.pitch[RightArm],"knife stroke");
    check(impact.pitch[LeftThigh]==base.pitch[LeftThigh]&&impact.bob==base.bob,"no root or leg change");
    gesture.advance(.5);
    check(!gesture.active()&&gesture.apply(base,true).pitch==base.pitch,"returns to gait");
    check(gesture.start("axe"),"axe gesture");
    gesture.advance(.19);
    check(gesture.apply(base,true).pitch[RightArm]>2.1,"axe anticipation");
    gesture.advance(.14);
    check(gesture.apply(base,true).pitch[RightArm]<1.,"axe impact");
    gesture.advance(1.);
    check(!gesture.active(),"axe recovers");
    check(gesture.start("bite"),"bite gesture");
    gesture.advance(.45);
    auto bite=gesture.apply(g.sample(),false);
    check(bite.pitch[LeftArm]>1.2&&bite.pitch[RightArm]>1.2,"infected lunge");
    gesture.reset();
    check(!gesture.active(),"reset");
    for(const auto* name: {"shot","reload"})
    {
        check(gesture.start(name),"ranged gesture start");
        gesture.advance(.10);
        auto animated=gesture.apply(base,true);
        check(animated.pitch[RightArm]!=base.pitch[RightArm],"ranged arm motion");
        check(animated.pitch[RightThigh]==base.pitch[RightThigh],"ranged legs unchanged");
        gesture.advance(2.);
        check(!gesture.active(),"ranged recovery");
    }
    Collapse collapse;
    check(!collapse.finished(),"collapse starts upright");
    Pose standing{};
    auto start=collapse.apply(standing);
    check(start.pitch[Pelvis]==0&&start.bob==0,"upright collapse start");
    collapse.advance(.4);
    auto halfway=collapse.apply(standing);
    check(halfway.pitch[Pelvis]>.7&&halfway.pitch[Pelvis]<.9,"halfway fall");
    check(halfway.bob<0&&halfway.bob>-.7,"lowering");
    collapse.advance(.4);
    auto dead=collapse.apply(walk);
    check(collapse.finished()&&std::abs(dead.pitch[Pelvis]-1.5707963267948966)<1e-9,"horizontal final pose");
    check(std::abs(dead.bob+.70)<1e-9&&dead.pitch[LeftThigh]==0,"settled corpse");
    collapse.advance(5.);
    check(collapse.apply(walk).pitch==dead.pitch,"persistent death pose");
    collapse.reset();
    collapse.advance(0.,true);
    check(collapse.finished(),"loaded finished death restores pose");
    collapse.reset();
    collapse.advance(-1.);
    check(collapse.progress()==0,"invalid time ignored");
    std::cout<<"Gait, gesture and collapse tests passed\n";
}
