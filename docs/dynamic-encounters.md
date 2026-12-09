# Dynamic encounters in the startup fixture

New games keep the three original infected and two original supply crates.
On the first unpaused update in LC Donor Geometry, the global script chooses
one to three additional infected from six separated lawn positions at least
12 metres from the player, and adds one or two distinct random supply types
to each existing crate. Native records, AI, inventory and corpse lifecycle
remain in charge. Existing guaranteed supplies are unchanged.

The roll is made once per new game, not on every visit or load. Global script
save data stores whether the initial roll is still pending; the engine stores
the resulting references and inventories. Old saves without the new state
are deliberately not changed. There is no automatic respawn or replenishment.
The positions are authored for this small fixture; generated cities will
need collision/navmesh-validated spawn markers and a separate streaming budget.

Run `luajit tests/test_encounters.lua` from the repository root. This checks
planning and the mocked engine boundary, not real graphical integration.
