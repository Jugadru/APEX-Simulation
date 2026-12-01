#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 2 || $# -gt 3 ]]; then
    echo "Uso: $0 /caminho/APEX-MODERNO-M01 /caminho/perfil-Godot [/caminho/texturas-PBR]" >&2
    exit 2
fi
here="$(cd "$(dirname "$0")" && pwd)"
source="$(realpath "$1")"
profile="$(realpath "$2")"
(cd "$source" && sha256sum --quiet -c "$here/m01-assets.sha256")
(cd "$profile" && sha256sum --quiet -c "$here/import-profile.sha256")
assets="$here/../../assets/next_gen_preview/m01"
mkdir -p "$assets"
for level in 0 1 2 3; do
    file="apex-monoposto-moderno-lod$level.glb"
    cp "$source/godot/assets/$file" "$assets/$file"
    sed 's@res://preserve_authored_mesh.gd@res://assets/next_gen_preview/m01/preserve_authored_mesh.gd@' \
        "$profile/import-profile.txt" > "$assets/$file.import"
done
cp "$profile/preserve_authored_mesh.gd" "$source/textures/livery-ember.png" \
    "$source/src/next_gen/godot/legacy-monoposto-moderno-contract.json" "$assets/"

if [[ $# == 3 ]]; then
    bakes="$(realpath "$3")"
    mkdir -p "$assets/pbr"
    python3 - "$bakes" "$assets/pbr" <<'PYTHON'
from hashlib import sha256
import json
from pathlib import Path
import sys

source, target = map(Path, sys.argv[1:])
stem = "apex-m01-lod0"
receipt = json.loads((source / f"{stem}.json").read_text())
payloads = {}
for channel in ("albedo", "normal", "orm", "emissive"):
    name = f"{stem}-{channel}.png"
    raw = (source / name).read_bytes()
    if sha256(raw).hexdigest() != receipt["sha256"][channel]:
        raise SystemExit(f"Unexpected bake checksum: {name}")
    payloads[name] = raw
for name, raw in payloads.items():
    (target / name).write_bytes(raw)
PYTHON
fi
