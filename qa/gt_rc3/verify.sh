#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
project="$(realpath "$here/../..")"
if [[ $# != 2 ]]; then
    echo "Uso: $0 /caminho/godot /diretorio/de/evidencias" >&2
    exit 2
fi
engine="$(realpath "$1")"
mkdir -p "$2"
out="$(realpath "$2")"
mkdir -p "$out"/{logs,captures,reports,profile}
cd "$project"

run() {
    local name="$1"
    shift
    local profile="$out/profile/$name"
    mkdir -p "$profile"/{data,config,cache}
    XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" \
        timeout 180 "$engine" "$@" > "$out/logs/$name.log" 2>&1
    if rg -q 'SCRIPT ERROR|^ERROR:' "$out/logs/$name.log"; then
        return 1
    fi
}

run import --headless --editor --import
for circuit in GBR ITA BEL SIN; do
    run "$circuit-original" --headless --script qa/gt_rc3/in_game.gd -- "$out" "$circuit" original
    run "$circuit-rc3" --headless --script qa/gt_rc3/in_game.gd -- "$out" "$circuit" rc3 --gt-rc3-preview
    python3 "$here/compare.py" "$out/reports/$circuit-original.json" \
        "$out/reports/$circuit-rc3.json" > "$out/logs/$circuit-parity.log"
done

for name in precision_mesh_0653_test hud_rebroadcast_06681_replay_isolation core_0642_save_migration_test \
    team_pit_06497_integration_test racecraft_0654_test; do
    run "$name" --headless --script "tests/$name.gd"
done
run pit_service_smoke_test-rc3 --headless --script tests/pit_service_smoke_test.gd -- --gt-rc3-preview
run gdunit --headless -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
    --ignoreHeadlessMode -a res://tests/gdunit -rd qa/gt_rc3/local_assets/gdunit
cp -r "$here/local_assets/gdunit" "$out/reports/"

for renderer in gl_compatibility forward_plus; do
    for mode in original rc3; do
        flags=(--capture)
        if [[ $mode == rc3 ]]; then flags+=(--gt-rc3-preview); fi
        __GL_SYNC_TO_VBLANK=0 run "$renderer-$mode" --rendering-method "$renderer" --resolution 1600x900 \
            --script qa/gt_rc3/in_game.gd -- "$out" GBR "$mode" "${flags[@]}"
        python3 "$here/compare.py" "$out/reports/GBR-$mode.json" \
            "$out/reports/GBR-$mode-$renderer.json" > "$out/logs/$renderer-$mode-parity.log"
    done
done
