#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
if [[ $# != 1 ]]; then
    echo "Uso: $0 /caminho/APEX-GT-C02" >&2
    exit 2
fi
source="$(realpath "$1")"
(
    cd "$source"
    sha256sum --quiet -c "$here/c02-assets.sha256"
)
assets="$here/../../assets/next_gen_preview/c02"
mkdir -p "$assets"
for level in 0 1 2 3; do
    file="apex-monoposto-2012-lod$level.glb"
    cp "$source/godot/assets/$file" "$assets/$file"
    cp "$source/src/next_gen/godot/import-profile.txt" "$assets/$file.import"
done
cp "$source/textures/livery-ember.png" "$assets/"
cp "$source/src/next_gen/godot/legacy-monoposto-2012-contract.json" "$assets/"
