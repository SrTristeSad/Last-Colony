# 3DWorld geometry bridge — first stage

The donor source is pinned in vendor/3DWorld and also available as an optional upstream submodule. Do not run the donor motor inside OpenMW. The temporary export hooks are applied to a separate full donor checkout, then run that generator as an offline development tool.

1. Obtain full pinned 3DWorld checkout and its required dependencies, see donor README. Run `python tools/patch-3dworld-export.py PATH_TO_DONOR`. This edits city_gen.cpp and gen_buildings.cpp, preserving original logic and licences.
2. Build donor with its own instructions. Set LC_ROAD_EXPORT and LC_BUILDING_EXPORT to distinct absolute CSV paths, then generate a city in 3DWorld. The road export hook runs after city generation; building export runs after initial city buildings. Furniture is lazy-generated, so may be absent. Rotated buildings emit bounds only. This stage has not been compiled in the donor.
3. Inspect CSVs, determine donor scale and origin, then run e.g. `python tools/import-3dworld.py buildings.csv --output build/donor/data --metres-per-unit SCALE --origin X Y Z` replacing SCALE/X/Y/Z with verified numbers. No guessed scale default.
4. Inspect resulting lastcolony-donor.omwgame in OpenMW-CS.

The CSV captures actual donor road segments, intersections, plots, building bounds, rooms, floors, ceilings, walls, doors and already-generated furniture bounds. The importer converts walls/floors/ceilings for unrotated buildings, roads with slope-preserving surfaces (including level roads) and flat intersections. It does not convert exterior building surfaces, roofs, door geometry, furnishings or terrain yet. A JSON road-centreline graph preserves widths, metric coordinates and provisional junction links using position and elevation. This is an intermediate format for the OpenRW adapter; it is not the OpenRW traffic system. It has no lanes, vehicle simulation, turn restrictions or authoritative donor connectivity. A bridge crossing a lower road must not connect solely on XY proximity. The editor cell is a geometry validation stage, not a playable world.

Tests use a synthetic fixture and check patch anchors against the imported donor source; they do not prove that the donor compiles or exports correctly.

## Traffic bridge
Supply both road and building CSVs to the importer if available. It writes lastcolony-traffic.json next to the content file. The road mesh uses 12cm placeholder thickness. Graph links use a 25cm intersection tolerance and exact endpoint deduplication to millimetre precision. Unconnected endpoints are preserved; verify donor coordinate conventions and explicit intersection links before using this for live traffic.
