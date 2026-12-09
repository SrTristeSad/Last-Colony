// SPDX-License-Identifier: GPL-3.0-or-later
#include "traffic.hpp"
#include <algorithm>
#include <limits>
#include <stdexcept>
#include <unordered_set>

namespace lc::traffic {
namespace {
Vec3 sub(Vec3 a, Vec3 b) { return {a.x-b.x,a.y-b.y,a.z-b.z}; }
Vec3 add(Vec3 a, Vec3 b) { return {a.x+b.x,a.y+b.y,a.z+b.z}; }
Vec3 mul(Vec3 a,double k) { return {a.x*k,a.y*k,a.z*k}; }
double norm(Vec3 a) { return std::hypot(a.x,a.y,a.z); }
bool finite(Vec3 a) { return std::isfinite(a.x)&&std::isfinite(a.y)&&std::isfinite(a.z); }
}
double separation(Vec3 a,Vec3 b) { return norm(sub(a,b)); }
double Edge::length() const {
    double result=0;
    for(std::size_t i=1;i<points.size();++i) result+=separation(points[i-1],points[i]);
    return result;
}
Graph Graph::load(std::istream& in) {
    std::string magic; unsigned version; std::size_t count;
    if(!(in>>magic>>version>>count)||magic!="LCROADS"||version!=1||count>1000000)
        throw std::runtime_error("Invalid road graph header");
    Graph g; std::unordered_set<std::string> ids;
    g.edges.reserve(count);
    for(std::size_t i=0;i<count;++i) {
        Edge e; int bidir; std::size_t n;
        if(!(in>>e.id>>e.from>>e.to>>e.width>>bidir>>n)||!std::isfinite(e.width)
           ||e.width<=0||(bidir!=0&&bidir!=1)||n<2||n>4096
           ||e.from==e.to||!ids.insert(e.id).second)
            throw std::runtime_error("Invalid road edge");
        e.bidirectional=bidir!=0;
        e.points.resize(n);
        for(auto& p:e.points)
            if(!(in>>p.x>>p.y>>p.z)||!finite(p)) throw std::runtime_error("Invalid road point");
        for(std::size_t k=1;k<n;++k)
            if(separation(e.points[k-1],e.points[k])<=1e-6)
                throw std::runtime_error("Duplicate adjacent road point");
        if(!std::isfinite(e.length())) throw std::runtime_error("Invalid road length");
        g.edges.push_back(std::move(e));
    }
    std::string extra;
    if(in>>extra) throw std::runtime_error("Unexpected trailing road data");
    return g;
}
const Edge& edgeById(const Graph& g,const std::string& id) {
    auto it=std::find_if(g.edges.begin(),g.edges.end(),[&](const Edge& e){return e.id==id;});
    if(it==g.edges.end()) throw std::runtime_error("Unknown road edge: "+id);
    return *it;
}
Pose pose(const Edge& e,const Vehicle& v,double laneWidth) {
    if(v.turn) return turnPose(*v.turn);
    if(e.points.size()<2||!std::isfinite(v.distance)||!std::isfinite(laneWidth)||laneWidth<=0)
        throw std::runtime_error("Invalid vehicle pose");
    double d=std::clamp(v.distance,0.,e.length());
    for(std::size_t i=1;i<e.points.size();++i) {
        const std::size_t a=v.reverse?e.points.size()-i:i-1;
        const std::size_t b=v.reverse?a-1:a+1;
        Vec3 dir=sub(e.points[b],e.points[a]); double len=norm(dir);
        if(len<=1e-6) continue;
        if(d<=len||i+1==e.points.size()) {
            double horiz=std::hypot(dir.x,dir.y);
            Vec3 p=add(e.points[a],mul(dir,std::clamp(d/len,0.,1.)));
            // Right-hand traffic: cross(direction, up), unlike donor GTA lane convention.
            if(horiz>1e-6) p=add(p,mul({dir.y/horiz,-dir.x/horiz,0},laneWidth/2));
            return {p,std::atan2(dir.y,dir.x)};
        }
        d-=len;
    }
    throw std::runtime_error("Degenerate vehicle path");
}
std::vector<Vehicle> planSpawns(const Graph& g,Vec3 camera,const SpawnPolicy& policy,
        const std::vector<Vehicle>& existing,const std::vector<Vec3>& otherActors,
        const std::function<bool(Vec3)>& visible) {
    // OpenRW-inspired: population budget, nearby spawn candidates, spacing
    // based on density, and avoiding visible spawns within half the radius.
    if(!finite(camera)||!std::isfinite(policy.radius)||policy.radius<=0
       ||!std::isfinite(policy.density)||policy.density<0||!std::isfinite(policy.laneWidth)
       ||policy.laneWidth<=0||!std::isfinite(policy.speed)||policy.speed<0)
        throw std::invalid_argument("Invalid spawn policy");
    if(policy.density==0||existing.size()>=policy.maxCars||policy.maxSpawn==0) return {};
    const auto budget=std::min(policy.maxSpawn,policy.maxCars-existing.size());
    const double spacing=15./policy.density;
    std::vector<Vec3> occupied=otherActors;
    for(const auto& v:existing) occupied.push_back(pose(edgeById(g,v.edge),v,policy.laneWidth).position);
    std::vector<Vehicle> spawned;
    for(const auto& e:g.edges) {
        if(e.width<2*policy.laneWidth||e.length()<2*policy.laneWidth) continue;
        for(int direction=0;direction<(e.bidirectional?2:1);++direction) {
            Vehicle v{e.id,direction!=0,e.length()/2,policy.speed};
            const auto p=pose(e,v,policy.laneWidth).position;
            double d=separation(camera,p);
            if(d>=policy.radius||d<policy.laneWidth||
               (d<=policy.radius/2&&visible&&visible(p))) continue;
            if(std::any_of(occupied.begin(),occupied.end(),[&](Vec3 a){return separation(a,p)<=spacing;})) continue;
            occupied.push_back(p);
            spawned.push_back(std::move(v));
            if(spawned.size()>=budget) return spawned;
        }
    }
    return spawned;
}
}
