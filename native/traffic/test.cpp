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
    std::vector<Vehicle> moving{{"a",false,g.edges[0].length()-1,3}};
    advanceTraffic(g,moving,1);
    check(moving[0].edge=="b"&&!moving[0].reverse&&moving[0].distance>0,"junction transition");
    std::vector<Vehicle> queue{{"a",false,8,8},{"a",false,14,0}};
    advanceTraffic(g,queue,.5);
    check(queue[1].distance-queue[0].distance>=5-1e-6,"following gap");
    std::vector<Vehicle> blockedExit{{"a",false,g.edges[0].length()-2,3},{"b",false,0,0}};
    DrivePolicy slow; slow.acceleration=.01;
    advanceTraffic(g,blockedExit,1,slow);
    check(blockedExit[0].edge=="a","blocked outgoing lane");
    std::vector<Vehicle> deadEnd{{"b",false,g.edges[1].length()-2,3}};
    advanceTraffic(g,deadEnd,3);
    check(deadEnd[0].edge=="b"&&deadEnd[0].speed<1e-6,"dead end stop");
    std::istringstream oneWay("LCROADS 1\n2\na A B 8 1 2\n0 0 0\n20 0 0\nb C B 8 0 2\n40 0 0\n20 0 0\n");
    auto directed=Graph::load(oneWay);
    std::vector<Vehicle> wrongWay{{"a",false,18,3}};
    advanceTraffic(directed,wrongWay,3);
    check(wrongWay[0].edge=="a"&&wrongWay[0].speed<1e-6,"one-way restriction");
    std::cout<<"Traffic tests passed\n";
}
