// SPDX-License-Identifier: GPL-3.0-or-later
#include "traffic.hpp"
#include <sstream>
#include <stdexcept>
#include <iostream>
using namespace lc::traffic;
void check(bool value,const char* message) { if(!value) throw std::runtime_error(message); }
int main() {
    std::istringstream in("LCROADS 1\n3\na A B 8 1 2\n10 0 0\n50 0 4\nb B C 8 1 2\n50 0 4\n50 40 4\nc X Y 2 1 2\n0 10 0\n40 10 0\n");
    auto g=Graph::load(in);
    check(g.edges.size()==3,"read graph");
    auto p=pose(g.edges[0],{"a",false,g.edges[0].length()/2,8});
    check(separation(p.position,{30,-1.5,2})<1e-6,"right lane and slope");
    auto r=pose(g.edges[0],{"a",true,g.edges[0].length()/2,8});
    check(separation(r.position,{30,1.5,2})<1e-6,"reverse lane");
    SpawnPolicy policy;policy.maxSpawn=5;policy.maxCars=2;
    auto sp=planSpawns(g,{0,0,0},policy,{},{},[](Vec3){return false;});
    check(sp.size()==2,"budget");
    check(sp[0].edge=="a"&&sp[1].edge=="b","spacing and narrow road");
    auto hidden=planSpawns(g,{0,0,0},policy,{},{},[](Vec3){return true;});
    check(hidden.size()==1&&hidden[0].edge=="b","visible midpoint suppressed");
    auto blocked=planSpawns(g,{0,0,0},policy,{},{{30,0,2}},[](Vec3){return false;});
    check(blocked.size()==1&&blocked[0].edge=="b","occupied road");
    policy.density=0;
    check(planSpawns(g,{0,0,0},policy,{},{},{}).empty(),"disabled traffic");
    std::istringstream bad("LCROADS 1\n1\nx A A 8 1 2\n0 0 0\n1 0 0\n");
    bool rejected=false;try { Graph::load(bad); } catch(const std::runtime_error&) { rejected=true; }
    check(rejected,"bad graph rejected");
    std::cout<<"Traffic tests passed\n";
}
