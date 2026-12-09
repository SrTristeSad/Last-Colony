# Independent startup compatibility fixture

This is a step toward running without Morrowind, not a playable release. It combines the original traffic loop, player/race/class records, all 1,521 mandatory legacy GMST defaults from the pinned OpenMW-CS source, compatibility globals, 27 skill slots, and 143 blank effect records. It loads no Morrowind master, and no GTA assets. Numeric settings are extracted from the editor's arrays with name/count validation, not guessed. Most text settings are blank as in the editor's new-game template; a few original English placeholders identify the basic UI. Skills and effects are compatibility data, not the final game design.

Generate with `python tools/generate-startup.py`. Test with `python tests/test_startup.py`. The output contains one master (lastcolony-startup.omwgame), generated meshes, and a traffic graph. Do not load it together with the editor-only master.

After compiling the modified engine, the diagnostic launcher is:

```sh
python tools/launch-startup.py --engine PATH_TO_OPENMW --resources PATH_TO_RESOURCES
```

Use absolute or project-relative paths; on Windows specify openmw.exe. Add --dry-run to generate the profile and print the proposed command without launching. The launcher sets an explicit config and isolated user-data directory under build/startup/profile, and replaces inherited data, content, archive, and groundcover lists. Do not point --profile at your existing OpenMW profile. It bypasses the main menu and requests LC Donor Geometry as the start cell, with traffic preview enabled and audio off.

Known blockers: an original rigid articulated humanoid is generated but its native loading, camera, collision and movement remain unverified; no animation sources yet, and no complete independent GUI/sky/effect assets or configuration. Native parsing of the full new master is requested in the engine CI; successful parser tests do not prove startup. Actual graphical launch still needs validation. No original Morrowind files should be added to work around these gaps. The demo street is synthetic rather than output from a live 3DWorld generator.

## Original actor preview
The startup generator now creates third- and first-person COLLADA meshes for lc_human. They have separate named joint transforms, rounded body segments, clothed original geometry and a Camera anchor. The third-person asset includes a hidden Collision node with 0.64 × 0.64 × 1.80 m dimensions. The native NPC and animation paths select these meshes only for lc_human and bypass Morrowind skeleton injection. The first-person mesh has arms but no head/body surfaces. It is a rigid placeholder, not a skinned mesh or animated character. Original player movement, the COLLADA plugin, transform naming, collision construction and native builds must still be exercised. The normal OpenMW NPC paths are unchanged.
