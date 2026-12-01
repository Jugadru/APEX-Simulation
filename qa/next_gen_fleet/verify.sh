#!/usr/bin/env bash
set -euo pipefail
project="$(cd "$(dirname "$0")/../.." && pwd)"
godot="$(realpath "$1")"
mkdir -p "$2"
out="$(realpath "$2")"
cd "$project"
mkdir -p "$out"/{logs,reports,captures}

run() {
    local name="$1"
    shift
    local profile="$out/profile/$name"
    mkdir -p "$profile"/{data/APEX_0650_SOUL_STAFF/objectdb_snapshots,config,cache}
    XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" \
        timeout 180 "$godot" "$@" > "$out/logs/$name.log" 2>&1
    if rg -n 'SCRIPT ERROR|^ERROR:' "$out/logs/$name.log"; then return 1; fi
}

compare() {
    python3 qa/gt_rc3/compare.py "$out/reports/$1-original.json" "$2" > "$out/logs/$3-parity.log"
}

run import --headless --editor --import
runner=(--script qa/gt_rc3/in_game.gd -- "$out")
for circuit in GBR ITA BEL SIN; do
    run "$circuit-original" --headless "${runner[@]}" "$circuit" original
    for mode in rc3 c02 m01 e04; do
        run "$circuit-$mode" --headless "${runner[@]}" "$circuit" "$mode" "--vehicle-preview=$mode"
        compare "$circuit" "$out/reports/$circuit-$mode.json" "$circuit-$mode"
    done
done

for pair in rc3:--gt-rc3-preview c02:--monoposto-2012-c02-preview m01:--monoposto-moderno-m01-preview e04:--endurance-e04-preview; do
    mode="${pair%:*}"
    flag="${pair#*:}"
    legacy_out="$out/legacy-$mode"
    mkdir -p "$legacy_out/reports"
    run "legacy-$mode" --headless --script qa/gt_rc3/in_game.gd -- "$legacy_out" GBR "$mode" "$flag"
    cp "$legacy_out/reports/GBR-$mode.json" "$out/reports/legacy-$mode.json"
    compare GBR "$out/reports/legacy-$mode.json" "legacy-$mode"
done

# Preserve the canonical reports before exercising inputs that select the original grid.
for edge in unknown conflict; do
    flags=(--vehicle-preview=unknown)
    if [[ $edge == conflict ]]; then flags=(--vehicle-preview=e04 --gt-rc3-preview); fi
    test_out="$out/$edge"
    mkdir -p "$test_out/reports"
    run "$edge" --headless --script qa/gt_rc3/in_game.gd -- "$test_out" GBR original "${flags[@]}"
    compare GBR "$test_out/reports/GBR-original.json" "$edge"
    cp "$test_out/reports/GBR-original.json" "$out/reports/$edge.json"
done

for mode in rc3 c02 m01 e04; do
    run "capture-$mode" --rendering-method gl_compatibility --resolution 1600x900 \
        "${runner[@]}" GBR "$mode" "--vehicle-preview=$mode" --capture
    compare GBR "$out/reports/GBR-$mode-gl_compatibility.json" "capture-$mode"
done
