# Traffic core — OpenRW adaptation stage 1

Reference: vendor/OpenRW/rwengine/src/ai/TrafficDirector.cpp and AIGraph.cpp, pinned upstream version in docs/3d-migration.md. The native implementation adapts the population policy (nearby nodes, density-dependent separation, camera visibility, population budget), with no GTA data or OpenRW rendering dependency.

The 3DWorld importer writes LCROADS v1 (lastcolony-traffic.lcr), a whitespace-delimited graph: header, edge count, then ID/from/to/width/bidirectional/point count followed by metric XYZ points. The C++ reader validates it. The core can propose vehicles at road midpoints and compute lane offsets, elevation and heading. Right-hand traffic, nominal 3m lanes, 15m/density spawn separation, and 80m spawn radius are provisional settings. It currently selects only one lane per direction, does not move vehicles between edges and scans all edges. No OpenMW entity/physics binding yet. Visibility requires a callback supplied by the actual engine.

Build and test:
```sh
cmake -S native/traffic -B build/traffic
cmake --build build/traffic
ctest --test-dir build/traffic --output-on-failure
```
Run the probe against an imported graph. The CI also tests the Python-to-C++ exchange using a synthetic road fixture. Actual donor exports, visual rendering, Bullet vehicle physics, pedestrians, driver AI, traffic lights and persistent vehicles remain unverified/unimplemented.
