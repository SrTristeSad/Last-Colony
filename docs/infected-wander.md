# Infected idle movement

The three infected variants now have different rest intervals and maximum
wander distances. The local controller uses native Travel AI packages for
short random walks within the original neighborhood. Before issuing a
wander destination it checks for a nearby floor and sweeps a small sphere
along the direct route against world, door and heightmap collision.

Perception, hearing and combat retain priority. Idle travel is cancelled on
attack, death, arrival, package completion, or a ten-second travel timeout.
The script forgets transient patrol state on load and lets the perception
controller cancel stale native Travel packages. No health, loot, spawn
budget, or native corpse lifecycle is changed.

This is bounded random wandering, not a authored patrol route or a
navmesh-validated procedural city system. The geometric checks reduce
invalid destinations but cannot guarantee complete paths or prevent all
collisions. The three types have provisional timing values. Unit tests
cover the pure state machine; actual NPC motion needs a gameplay test.
