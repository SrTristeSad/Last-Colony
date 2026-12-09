// SPDX-License-Identifier: GPL-3.0-or-later
#include "traffic.hpp"
#include <algorithm>
#include <limits>
#include <stdexcept>
#include <unordered_map>
#include <unordered_set>
#include <utility>

namespace lc::traffic {
namespace {
struct Choice { const Edge* edge{}; bool reverse{}; };
using Adjacency=std::unordered_map<std::string,std::vector<Choice>>;
const std::string& destination(const Edge& e,bool reverse) { return reverse?e.from:e.to; }
double angle(const Edge& e,bool reverse,bool ending) {
    const bool back=reverse!=ending;
    const auto a=back?e.points.back():e.points.front();
    const auto b=back?e.points[e.points.size()-2]:e.points[1];
    return ending?std::atan2(a.y-b.y,a.x-b.x):std::atan2(b.y-a.y,b.x-a.x);
}
Choice nextRoad(const Adjacency& adj,const Edge& current,bool reverse,double laneWidth) {
    const auto it=adj.find(destination(current,reverse));
    if(it==adj.end()) return {};
    Choice best;
    double score=-2;
    for(auto c:it->second) {
        if(c.edge==&current||c.edge->width<2*laneWidth||c.edge->length()<laneWidth) continue;
        const double alignment=std::cos(angle(current,reverse,true)-angle(*c.edge,c.reverse,false));
        if(!best.edge||alignment>score+1e-9||
           (std::abs(alignment-score)<=1e-9&&c.edge->id<best.edge->id)) {
            best=c;score=alignment;
        }
    }
    // Do not perform an unsafe U-turn at dead ends.
    return best;
}
double gapAhead(const std::vector<Vehicle>& cars,std::size_t self,const std::string& edge,
                bool reverse,double from) {
    double gap=std::numeric_limits<double>::infinity();
    for(std::size_t i=0;i<cars.size();++i) {
        const auto& other=cars[i];
        if(i!=self&&other.edge==edge&&other.reverse==reverse&&other.distance>=from)
            gap=std::min(gap,other.distance-from);
    }
    return gap;
}
bool validPositive(double v) {return std::isfinite(v)&&v>0;}
}
void advanceTraffic(const Graph& graph,std::vector<Vehicle>& cars,double seconds,const DrivePolicy& p) {
    if(!std::isfinite(seconds)||seconds<0||seconds>10||
       !validPositive(p.cruiseSpeed)||!validPositive(p.acceleration)||!validPositive(p.braking)||
       !validPositive(p.junctionSpeed)||!validPositive(p.minimumGap)||!validPositive(p.laneWidth))
        throw std::invalid_argument("Invalid traffic step or policy");
    if(seconds==0||cars.empty()) return;
    Adjacency adj;
    std::unordered_map<std::string,const Edge*> edges;
    for(const auto& e:graph.edges) {
        edges.emplace(e.id,&e);
        adj[e.from].push_back({&e,false});
        if(e.bidirectional) adj[e.to].push_back({&e,true});
    }
    for(const auto& v:cars) {
        auto it=edges.find(v.edge);
        if(it==edges.end()||(v.reverse&&!it->second->bidirectional)||
           !std::isfinite(v.distance)||v.distance<0||v.distance>it->second->length()+1e-6||
           !std::isfinite(v.speed)||v.speed<0)
            throw std::invalid_argument("Invalid vehicle state");
    }
    // Subdivide elapsed time, including large frames; a crossing is reserved
    // by at most one vehicle per substep. This is not a full junction scheduler.
    const auto count=static_cast<unsigned>(std::ceil(seconds/.05));
    const double dt=seconds/count;
    for(unsigned step=0;step<count;++step) {
        std::unordered_set<std::string> usedJunctions;
        // Stable processing order: frontmost vehicles on a lane first.
        std::vector<std::size_t> order(cars.size());
        for(std::size_t i=0;i<cars.size();++i) order[i]=i;
        std::stable_sort(order.begin(),order.end(),[&](auto a,auto b) {
            const auto& x=cars[a];const auto& y=cars[b];
            if(x.edge!=y.edge) return x.edge<y.edge;
            if(x.reverse!=y.reverse) return x.reverse<y.reverse;
            return x.distance>y.distance;
        });
        for(auto i:order) {
            auto& v=cars[i];
            const auto& e=*edges.at(v.edge);
            const double remaining=std::max(0.,e.length()-v.distance);
            const auto& node=destination(e,v.reverse);
            const Choice next=nextRoad(adj,e,v.reverse,p.laneWidth);
            const double ahead=gapAhead(cars,i,v.edge,v.reverse,v.distance);
            double free=std::max(0.,ahead-p.minimumGap);
            bool canCross=next.edge&&!usedJunctions.count(node);
            double outgoing=0;
            if(next.edge) {
                outgoing=std::max(0.,gapAhead(cars,i,next.edge->id,next.reverse,0)-p.minimumGap);
                canCross=canCross&&outgoing>1e-6;
            }
            double target=std::min(p.cruiseSpeed,std::sqrt(2*p.braking*free));
            if(canCross) {
                target=std::min(target,std::sqrt(p.junctionSpeed*p.junctionSpeed+2*p.braking*remaining));
            } else {
                // Queue before the node (never reverse or teleport backwards).
                const double stop=std::max(0.,remaining-.5);
                free=std::min(free,stop);
                target=std::min(target,std::sqrt(2*p.braking*stop));
            }
            const double speed=std::clamp(target,std::max(0.,v.speed-p.braking*dt),v.speed+p.acceleration*dt);
            double travel=std::min(speed*dt,free);
            if(travel>=remaining&&canCross) {
                const double extra=std::min({std::max(0.,travel-remaining),outgoing,next.edge->length()});
                usedJunctions.insert(node);
                v.edge=next.edge->id;v.reverse=next.reverse;v.distance=extra;
                v.speed=(remaining+extra)/dt;
            } else {
                travel=std::min(travel,remaining);
                v.distance+=travel;
                v.speed=travel/dt;
            }
        }
    }
}
}
