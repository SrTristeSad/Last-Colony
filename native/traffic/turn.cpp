// SPDX-License-Identifier: GPL-3.0-or-later
#include "traffic.hpp"
#include <algorithm>
#include <stdexcept>

namespace lc::traffic {
namespace {
Vec3 mix(Vec3 a,Vec3 b,double t) {
    return {a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z+(b.z-a.z)*t};
}
Vec3 point(const Turn& turn,double t) {
    const auto& c=turn.control;
    return mix(mix(mix(c[0],c[1],t),mix(c[1],c[2],t),t),
               mix(mix(c[1],c[2],t),mix(c[2],c[3],t),t),t);
}
}
Turn makeTurn(const Edge& incoming,const Vehicle& current,const Edge& outgoing,
              bool reverse,double exitDistance,double laneWidth) {
    auto start=pose(incoming,current,laneWidth);
    auto finish=pose(outgoing,Vehicle{outgoing.id,reverse,exitDistance,0},laneWidth);
    const double handle=std::max(.1,separation(start.position,finish.position)/3);
    Turn t;
    t.junction=current.reverse?incoming.from:incoming.to;
    t.incomingEdge=incoming.id;t.incomingReverse=current.reverse;
    t.incomingDistance=current.distance;t.exitDistance=exitDistance;
    t.control={start.position,
        Vec3{start.position.x+std::cos(start.yaw)*handle,
             start.position.y+std::sin(start.yaw)*handle,
             mix(start.position,finish.position,1./3).z},
        Vec3{finish.position.x-std::cos(finish.yaw)*handle,
             finish.position.y-std::sin(finish.yaw)*handle,
             mix(start.position,finish.position,2./3).z},
        finish.position};
    for(std::size_t i=1;i<t.arc.size();++i)
        t.arc[i]=t.arc[i-1]+separation(point(t,double(i-1)/32),point(t,double(i)/32));
    if(!std::isfinite(t.arc.back())||t.arc.back()<1e-6)
        throw std::runtime_error("Invalid junction connector");
    return t;
}
Pose turnPose(const Turn& turn) {
    const double d=std::clamp(turn.travelled,0.,turn.arc.back());
    auto it=std::upper_bound(turn.arc.begin(),turn.arc.end(),d);
    std::size_t i=std::clamp<std::size_t>(it-turn.arc.begin(),1,32);
    double span=turn.arc[i]-turn.arc[i-1];
    double t=(i-1+(span>0?(d-turn.arc[i-1])/span:0))/32.;
    const auto& c=turn.control;
    const auto a=mix(mix(c[0],c[1],t),mix(c[1],c[2],t),t);
    const auto b=mix(mix(c[1],c[2],t),mix(c[2],c[3],t),t);
    return {point(turn,t),std::atan2(b.y-a.y,b.x-a.x)};
}
}
