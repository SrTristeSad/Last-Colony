# First original 3D preview

Generate: python tools/generate-preview.py
Test: python tests/test_preview.py

The generator writes a self-contained ESM3 content file and original COLLADA meshes for one interior editor cell, LC Test Street. No commercial assets are needed. The cell has a ground patch, road, a house with open entrance, internal partition, sloping gable roof and simple furniture. Objects are individually referenced and have stable deterministic IDs. Coordinates are in metres at authoring time and converted using the pinned OpenMW Constants::UnitsPerMeter (69.99125109).

Open the .omwgame in a matching OpenMW-CS and inspect the cell in the editor (configure the generated data directory as an OpenMW data path). The preview is not a standalone playable game: player, races, animations, required settings and exterior terrain are not implemented. It uses original geometry, not the 3DWorld generator yet. The COLLADA plugin and mesh orientation/materials/collision still need a graphical check. GitHub Actions generates the preview artifact independently of the engine build and attempts a native ESM parsing check and engine build.

The roof now has two thin panels and separate gables; front wall sections form open window apertures. The cell is internal to avoid requiring a landscape/region record during initial verification.

## Experimental RPG bootstrap
Run `python tools/generate-preview.py --bootstrap --output build/bootstrap/data`. This separately exports a player NPC record, human race and survivor class with base stats. No skeleton, animation, head, body parts or complete gameplay settings are present yet. Do not treat the bootstrap file as a playable game; native parsing and visual validation remain outstanding. Use the editor-only preview independently (do not load both files together).\n