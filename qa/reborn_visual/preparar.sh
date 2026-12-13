#!/usr/bin/env bash
set -euo pipefail

if [[ "$#" -ne 2 ]]; then
    printf 'Uso: bash %s /pasta/dos/projetos-APEX /caminho/blender\n' "$0" >&2
    exit 2
fi

workspace="$(realpath "$1")"
blender="$(realpath "$2")"
cd "$(dirname "$0")/../.."
temporary="$(mktemp -d)"
trap 'rm -r -- "$temporary"' EXIT

python3 - "$workspace" > "$temporary/fontes.tsv" <<'PY'
from hashlib import file_digest
import json
from pathlib import Path
import sys

codes = {"c02": "reborn-2012", "e04": "reborn-endurance", "rc3": "reborn-gt"}
manifest = Path("qa/reborn_visual/candidatos.json")
for entry in json.loads(manifest.read_text())["modelos"]:
    source = Path(sys.argv[1], entry["arquivo"])
    with source.open("rb") as stream:
        if file_digest(stream, "sha256").hexdigest() != entry["sha256"]:
            sys.exit(f"GLB diferente da revisão registrada: {source}")
    profile = entry["perfil_atual"]
    print(profile, codes[profile], source, sep="\t")
PY

# Keep the previous staging intact until all three conversions complete.
while IFS=$'\t' read -r profile code source; do
    "$blender" -b --python-exit-code 1 -P qa/reborn_visual/gerar_lods.py -- \
        "$source" "$temporary/$code" --perfil "$profile"
done < "$temporary/fontes.tsv"

while IFS=$'\t' read -r _ code _; do
    destination="assets/next_gen_preview/$code"
    mkdir -p "$destination"
    for file in "$temporary/$code/"apex-reborn-lod?.glb; do
        scene="$destination/${file##*/}"
        cp "$file" "$scene"
        sed '/import_script\/path=/d; s/gltf\/embedded_image_handling=3/gltf\/embedded_image_handling=1/' \
            qa/endurance_e04/import-profile.txt > "$scene.import"
    done
    cp "$temporary/$code/geracao-lods.json" "$destination/"
done < "$temporary/fontes.tsv"
