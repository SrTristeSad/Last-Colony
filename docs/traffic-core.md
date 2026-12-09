# Traffic core — OpenRW adaptation stage 3

Reference: vendor/OpenRW/rwengine/src/ai/TrafficDirector.cpp and AIGraph.cpp, pinned upstream version in docs/3d-migration.md. The native implementation adapts the population policy (nearby nodes, density-dependent separation, camera visibility, population budget), with no GTA data or OpenRW rendering dependency.

The 3DWorld importer writes LCROADS v1 (lastcolony-traffic.lcr), a whitespace-delimited graph: header, edge count, then ID/from/to/width/bidirectional/point count followed by metric XYZ points. The C++ reader validates it. The core can propose vehicles at road midpoints and compute lane offsets, elevation and heading. Right-hand traffic, nominal 3m lanes, 15m/density spawn separation, and 80m spawn radius are provisional settings. It selects one lane per direction and scans all edges for spawning. The kinematic stepper moves vehicles along the graph, chooses the straightest permitted connected street (stable ID tie-break), reduces target speed near junctions, maintains a simple same-lane following gap and queues when the outgoing lane is occupied. Dead ends stop rather than attempt a U-turn. No OpenMW entity/physics binding yet. Visibility requires a callback supplied by the actual engine.

Build and test:
```sh
cmake -S native/traffic -B build/traffic
cmake --build build/traffic
ctest --test-dir build/traffic --output-on-failure
```
Run the probe against an imported graph. The CI also tests the Python-to-C++ exchange using a synthetic road fixture. Actual donor exports, visual rendering, Bullet vehicle physics, pedestrians, driver AI, traffic lights and persistent vehicles remain unverified/unimplemented.

## Motion limitations
The motion module uses 50ms maximum substeps and a junction reservation held across connector traversal, not a full collision or right-of-way system. Default speed 8m/s, junction speed 3m/s, acceleration 2m/s², braking 4m/s², and minimum centre spacing 5m are provisional. Hard gap caps may brake abruptly. Lane offsets are calculated separately on each polyline segment; opposing/crossing collision checks, lane changes, signals, destination routing, Bullet physics and the OpenMW entity binding remain to be implemented. The probe accepts an optional elapsed time in seconds (0–10).

## Curved junction connectors
The C++ turn module builds cubic Bezier connectors between lane poses, trims the approach and exit by up to 3m, and samples arc length at 32 intervals. A car traversing a connector reserves its junction and blocks the incoming and outgoing lanes conservatively. Positions and horizontal heading are continuous at the connector ends. This is a provisional kinematic model, not steering or suspension physics; the curve is not validated against exact intersection polygons, and lane poses can still be discontinuous at intermediate polyline bends. No claim of collision-free traffic. Native OpenMW rendering is not connected yet.
