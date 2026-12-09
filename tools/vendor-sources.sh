#!/usr/bin/env bash
# Run from a clean checkout, with submodules not initialized.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
if [[ -n "$(git status --porcelain)" ]]; then
    echo "Use a clean checkout." >&2
    exit 1
fi
if [[ -e engine/openmw/CMakeLists.txt || -e vendor/3DWorld || -e vendor/OpenRW ]]; then
    echo "Use a fresh checkout before source import; do not overwrite existing sources." >&2
    exit 1
fi
fetch_source() {
    git fetch --no-tags --depth=1 "$1" "$2"
    test "$(git rev-parse FETCH_HEAD)" = "$2"
}
fetch_source https://github.com/OpenMW/openmw.git 383d8a9ae3ada0558cc46d924500038ebc31517a
git rm --cached engine/openmw
git config -f .gitmodules --remove-section submodule.engine/openmw
git add .gitmodules
git read-tree --prefix=engine/openmw/ 383d8a9ae3ada0558cc46d924500038ebc31517a
git checkout-index --all
# Retain donor submodules as provenance; store source-only snapshots locally.
mkdir -p vendor/3DWorld vendor/OpenRW
fetch_source https://github.com/fegennari/3DWorld.git 52e0f68c0483123867bb3ff2e0fe9674048376ea
git archive FETCH_HEAD src shaders LICENSE CREDITS.md README.md image_and_model_credits.txt | tar -x -C vendor/3DWorld
fetch_source https://github.com/rwengine/openrw.git 5c5f266b71aa55aeec8cb4d823f19e7c4348f3bd
git archive FETCH_HEAD rwcore rwengine rwgame tests COPYING README.md CMakeLists.txt cmake | tar -x -C vendor/OpenRW
git add -f vendor/3DWorld vendor/OpenRW
test -f engine/openmw/CMakeLists.txt
test -f vendor/3DWorld/src/city_gen.cpp
test -f vendor/OpenRW/rwengine/src/ai/TrafficDirector.cpp
git diff --cached --stat | tail -n 1
echo "Source snapshots staged. Review and commit."
