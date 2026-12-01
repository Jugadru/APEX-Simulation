#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
source="$(realpath "$1")"
(cd "$source" && sha256sum --quiet -c "$here/inputs.sha256")
assets="$here/../../assets/next_gen_preview/e04"
mkdir -p "$assets"
for level in 0 1 2 3; do
    file="apex-endurance-lod$level.glb"
    cp "$source/godot/assets/$file" "$assets/$file"
    sed 's@res://preserve_authored_mesh.gd@res://assets/next_gen_preview/e04/preserve_authored_mesh.gd@' "$here/import-profile.txt" > "$assets/$file.import"
done
cp "$source/godot/"{legacy-endurance-contract.json,preserve_authored_mesh.gd} "$source/textures/livery-ember.png" "$assets/"
