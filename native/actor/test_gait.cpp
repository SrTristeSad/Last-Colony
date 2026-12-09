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
    std::cout<<"Gait tests passed\n";
}
