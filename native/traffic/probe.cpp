// SPDX-License-Identifier: GPL-3.0-or-later
#include "traffic.hpp"
#include <fstream>
#include <iostream>
int main(int argc,char** argv) {
    if(argc<2||argc>3) { std::cerr<<"Usage: lc_traffic_probe graph.lcr [seconds]\n";return 2; }
    try {
        std::ifstream in(argv[1]);
        auto graph=lc::traffic::Graph::load(in);
        auto vehicles=lc::traffic::planSpawns(graph,{0,0,0},{},{},{},[](auto){return false;});
        if(argc==3) lc::traffic::advanceTraffic(graph,vehicles,std::stod(argv[2]));
        std::cout<<"Road segments: "<<graph.edges.size()<<"\n";
        for(const auto& v:vehicles) {
            auto p=lc::traffic::pose(lc::traffic::edgeById(graph,v.edge),v);
            std::cout<<v.edge<<" "<<p.position.x<<" "<<p.position.y<<" "<<p.position.z<<" "<<p.yaw<<"\n";
        }
        return 0;
    } catch(const std::exception& e) { std::cerr<<e.what()<<"\n";return 1; }
}
