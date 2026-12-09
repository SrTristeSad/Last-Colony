# Independent startup compatibility fixture

This is a step toward running without Morrowind, not a playable release. It combines the original traffic loop, player/race/class records, all 1,521 mandatory legacy GMST defaults from the pinned OpenMW-CS source, compatibility globals, 27 skill slots, and 143 blank effect records. It loads no Morrowind master, and no GTA assets. Numeric settings are extracted from the editor's arrays with name/count validation, not guessed. Most text settings are blank as in the editor's new-game template; a few original English placeholders identify the basic UI. Skills and effects are compatibility data, not the final game design.

Generate with `python tools/generate-startup.py`. Test with `python tests/test_startup.py`. The output contains one master (lastcolony-startup.omwgame), generated meshes, and a traffic graph. Do not load it together with the editor-only master.

After compiling the modified engine, the diagnostic launcher is:

```sh
python tools/launch-startup.py --engine PATH_TO_OPENMW --resources PATH_TO_RESOURCES
```

Use absolute or project-relative paths; on Windows specify openmw.exe. Add --dry-run to generate the profile and print the proposed command without launching. The launcher sets an explicit config and isolated user-data directory under build/startup/profile, and replaces inherited data, content, archive, and groundcover lists. Do not point --profile at your existing OpenMW profile. It bypasses the main menu and requests LC Donor Geometry as the start cell, with traffic preview enabled and audio off.

Known blockers: an original rigid articulated humanoid is generated but its native loading, camera, collision and movement remain unverified; procedural idle, walk and run poses are implemented but native joint binding and rendering remain unverified, and no complete independent GUI/sky/effect assets or configuration. Native parsing of the full new master is requested in the engine CI; successful parser tests do not prove startup. Actual graphical launch still needs validation. No original Morrowind files should be added to work around these gaps. The demo street is synthetic rather than output from a live 3DWorld generator.

## Original actor preview
The startup generator now creates third- and first-person COLLADA meshes for lc_human. They have separate named joint transforms, rounded body segments, clothed original geometry and a Camera anchor. The third-person asset includes a hidden Collision node with 0.64 × 0.64 × 1.80 m dimensions. The native NPC and animation paths select these meshes only for lc_human and bypass Morrowind skeleton injection. The first-person mesh has arms but no head/body surfaces. It is a rigid articulated placeholder, not a skinned mesh. Original player movement, the COLLADA plugin, transform naming, collision construction and native builds must still be exercised. The normal OpenMW NPC paths are unchanged.

## Procedural locomotion
The lc_human preview uses a native C++ distance-driven gait. Idle breathing, opposite arm/leg swing, knee flexion, walk-to-run interpolation, and a reduced first-person pose are generated from measured XY travel. The physics controller remains authoritative; no animation root motion is fed back. The joint transforms are protected from static mesh optimization and recalculated from bind pose each update. The code resets on large displacement or actor rebinding. Nominal stride, speed transition and pose angles are experimental; there is no foot IK, contact-aware animation, separate sideways/backward motion, jump/crouch animation, combat animation or animation blending with authored clips yet. The head and hands are placeholders. Native loading and live control remain unverified. Actor core checks compile the gait math in isolation.
