# Exploration population (experimental)

The original test neighborhood now has three encounter sectors, each with
three authored candidate markers. Every second of unpaused simulation, after
a short startup delay, the global controller can activate one unused sector.
A candidate must be 18–28 metres from the player and at least four metres
from every enabled NPC (including corpses). At most two actors per sector,
six additional regional actors per new game and eight living infected in
the test cell are allowed. The initial encounter script is unchanged.

Activation is one-shot and recorded in global save data before native spawn
actions. No corpse or inventory is removed or replenished; no actor is
despawned. If the live cap is reached, unused sectors can activate later.
Old saves without this script's saved state are not retroactively populated.
The distance filter is not an occlusion or navmesh test; visible pop-in is
still possible. Markers must be replaced by validated procedural-city data
before extending the controller to larger maps.

Run `luajit tests/test_population.lua` to test planning and mocked native
lifecycle. Full gameplay and save/load verification remains separate.
