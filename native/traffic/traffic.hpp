// SPDX-License-Identifier: GPL-3.0-or-later
// Adaptation of traffic population concepts from OpenRW TrafficDirector.cpp.
// Original project: https://github.com/rwengine/openrw (see vendor/OpenRW/COPYING).
#pragma once
#include <array>
#include <optional>
#include <cmath>
#include <cstddef>
#include <functional>
#include <istream>
#include <string>
#include <vector>

namespace lc::traffic {
struct Vec3 { double x{}, y{}, z{}; };
struct Edge {
    std::string id, from, to;
    double width{};
    bool bidirectional{};
    std::vector<Vec3> points;
    double length() const;
};
struct Graph {
    std::vector<Edge> edges;
    static Graph load(std::istream&);
};
struct Turn {
    std::string junction, incomingEdge;
    bool incomingReverse{};
    double incomingDistance{}, exitDistance{}, travelled{};
    std::array<Vec3,4> control{};
    std::array<double,33> arc{};
};
struct Vehicle {
    std::string edge;
    bool reverse{};
    double distance{}; // metres along centreline measured from the chosen direction
    double speed{};    // metres per second
    std::optional<Turn> turn{};
};
struct Pose { Vec3 position; double yaw{}; };
struct SpawnPolicy {
    double radius{80}, density{1}, laneWidth{3}, speed{8};
    std::size_t maxCars{10}, maxSpawn{2};
};
struct DrivePolicy {
    double cruiseSpeed{8}, acceleration{2}, braking{4}, junctionSpeed{3};
    double minimumGap{5}, laneWidth{3};
};
// Deterministic kinematic prototype; does not own rendering or physics objects.
void advanceTraffic(const Graph&, std::vector<Vehicle>&, double seconds,
                    const DrivePolicy& = {});
double separation(Vec3 a, Vec3 b);
Pose pose(const Edge&, const Vehicle&, double laneWidth=3);
Turn makeTurn(const Edge& incoming, const Vehicle& current, const Edge& outgoing,
              bool reverse, double exitDistance, double laneWidth);
Pose turnPose(const Turn&);
std::vector<Vehicle> planSpawns(const Graph&, Vec3 camera, const SpawnPolicy&,
    const std::vector<Vehicle>& existing, const std::vector<Vec3>& otherActors,
    const std::function<bool(Vec3)>& visible);
const Edge& edgeById(const Graph&, const std::string&);
}
