#!/usr/bin/env bash
set -euo pipefail
project="$(cd "$(dirname "$0")/../.." && pwd)"
packages="$(realpath "$1")"
profile="$(realpath "$2")"
(cd "$packages" && sha256sum --quiet -c "$project/qa/next_gen_fleet/manifests.sha256")

"$project/qa/gt_rc3/stage.sh" "$packages/APEX-GT-RC3"
"$project/qa/monoposto_2012_c02/stage.sh" "$packages/APEX-2012-C02"
"$project/qa/monoposto_moderno_m01/stage.sh" "$packages/APEX-MODERNO-M01" "$profile"
"$project/qa/endurance_e04/stage.sh" "$packages/APEX-ENDURANCE-E04"

# M01 staging verifies the profile digest before the same profile is applied to the earlier packages.
for directory in qa/gt_rc3/local_assets qa/monoposto_2012_c02/local_assets; do
    cp "$profile/preserve_authored_mesh.gd" "$project/$directory/"
    for model in "$project/$directory/"*.glb; do
        sed "s@res://preserve_authored_mesh.gd@res://$directory/preserve_authored_mesh.gd@" \
            "$profile/import-profile.txt" > "$model.import"
    done
done
