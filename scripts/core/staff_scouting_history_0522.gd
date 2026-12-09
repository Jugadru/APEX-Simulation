extends RefCounted
## Completed-GP observations, never reconstructed from current state on reload.
const Watch = preload("res://scripts/core/staff_watchlist_0521.gd")
const KEY := "staff_scouting_history"
const SCHEMA := 1
const STATUSES := ["unobserved", "employed", "unassigned", "ambiguous_legacy", "unknown"]

static func _positive_int(value: Variant) -> bool:
    return (value is int or value is float) and value > 0 and value < 9007199254740992.0 and value == floor(value)

static func _record_valid(row: Variant) -> bool:
    if not row is Dictionary or row.size() != 3 or not Watch._valid_target(row.get("target")) or not row.get("status") in STATUSES or not row.get("observations") is Array:
        return false
    var observations: Array = row["observations"]
    var seen := {}
    for obs in observations:
        if not obs is Dictionary or obs.size() != 3 or not obs.get("person_id") is String or not Watch._valid_target("person:" + obs["person_id"]):
            return false
        if seen.has(obs["person_id"]):
            return false
        seen[obs["person_id"]] = true
        if row["target"].begins_with("person:") and row["target"] != "person:" + obs["person_id"]:
            return false
        if obs.get("employment") == "observed_active":
            if not obs.get("employer_team_key") is String or str(obs["employer_team_key"]).strip_edges().is_empty():
                return false
        elif obs.get("employment") != "observed_unassigned" or not obs.has("employer_team_key") or obs["employer_team_key"] != null:
            return false
    match row["status"]:
        "unknown", "unobserved":
            return observations.is_empty()
        "employed":
            return observations.size() == 1 and observations[0]["employment"] == "observed_active"
        "unassigned":
            return observations.size() == 1 and observations[0]["employment"] == "observed_unassigned"
        "ambiguous_legacy":
            return row["target"].begins_with("catalog:") and observations.size() > 1
    return false

static func ledger(state: Dictionary) -> Variant:
    if not state.has(KEY):
        return {"schema": SCHEMA, "frames": []}
    var raw: Variant = state[KEY]
    if not raw is Dictionary or raw.size() != 2 or not _positive_int(raw.get("schema")) or raw["schema"] != SCHEMA or not raw.get("frames") is Array:
        return null
    var last := Vector2i.ZERO
    var frames := []
    for frame in raw["frames"]:
        if not frame is Dictionary or frame.size() != 3 or not _positive_int(frame.get("season_serial")) or not _positive_int(frame.get("round")) or not frame.get("reports") is Array or frame["reports"].is_empty():
            return null
        var serial: int = int(frame["season_serial"])
        var round_n: int = int(frame["round"])
        if serial > 2147483647 or round_n > 2147483647 or serial < last.x or (serial == last.x and round_n <= last.y):
            return null
        last = Vector2i(serial, round_n)
        var targets := {}
        for row in frame["reports"]:
            if not _record_valid(row) or targets.has(row["target"]):
                return null
            targets[row["target"]] = true
        frames.append({"season_serial": serial, "round": round_n, "reports": frame["reports"].duplicate(true)})
    return {"schema": SCHEMA, "frames": frames}

static func project(state: Dictionary) -> Dictionary:
    var saved: Variant = ledger(state)
    var result := {"schema": SCHEMA, "status": "ok" if saved != null else "blocked",
        "read_only": true, "source": "completed_gp_snapshot", "by_target": {}}
    if saved == null:
        return result
    for frame in saved["frames"]:
        for row in frame["reports"]:
            var target: String = row["target"]
            if not result["by_target"].has(target):
                result["by_target"][target] = []
            result["by_target"][target].append({"season_serial": frame["season_serial"], "round": frame["round"],
                "status": row["status"], "observations": row["observations"]})
    return result

static func plan(state: Dictionary, market: Dictionary, serial: int, round_n: int) -> Dictionary:
    var no_change := {"changed": false, "ok": false}
    if serial <= 0 or round_n <= 0 or serial > 2147483647 or round_n > 2147483647:
        return no_change
    var saved: Variant = ledger(state)
    if saved == null:
        return no_change
    var frames: Array = saved["frames"]
    if not frames.is_empty():
        var last: Dictionary = frames.back()
        if serial < last["season_serial"] or (serial == last["season_serial"] and round_n <= last["round"]):
            return {"changed": false, "ok": true}
    var watched := Watch.project(state, market)
    if watched["status"] != "ok":
        return no_change
    if watched["targets"].is_empty():
        return {"changed": false, "ok": true}
    var reports := []
    for entry in watched["entries"]:
        var row := {"target": entry["report_id"], "status": entry["status"], "observations": []}
        # Partial market evidence is not a confirmed employment observation.
        if row["status"] != "unknown":
            for obs in entry["observations"]:
                row["observations"].append({"person_id": obs["person_id"], "employment": obs["employment"],
                    "employer_team_key": obs["employer_team_key"]})
        if not _record_valid(row):
            return no_change
        reports.append(row)
    frames.append({"season_serial": serial, "round": round_n, "reports": reports})
    return {"changed": true, "ok": true, "ledger": saved}
