extends RefCounted
## Persistent interest only. No contract authority, rating or inferred history.
const Scouting = preload("res://scripts/core/staff_scouting_052.gd")
const KEY := "staff_watchlist"
const SCHEMA := 1

static func _valid_target(value: Variant) -> bool:
    if not value is String:
        return false
    if value.begins_with("catalog:"):
        return not value.trim_prefix("catalog:").strip_edges().is_empty()
    if not value.begins_with("person:apex:legacy:v1:"):
        return false
    var digest: String = value.trim_prefix("person:apex:legacy:v1:")
    if digest.length() != 64:
        return false
    for ch in digest:
        if not ch in "0123456789abcdef":
            return false
    return true

static func ledger(state: Dictionary) -> Variant:
    if not state.has(KEY):
        return {"schema": SCHEMA, "targets": []}
    var raw: Variant = state[KEY]
    if not raw is Dictionary or raw.size() != 2 or not (raw.get("schema") is int or raw.get("schema") is float) or raw["schema"] != SCHEMA or not raw.get("targets") is Array:
        return null
    var seen := {}
    for target in raw["targets"]:
        if not _valid_target(target) or seen.has(target):
            return null
        seen[target] = true
    var targets: Array = raw["targets"].duplicate()
    targets.sort()
    return {"schema": SCHEMA, "targets": targets}

static func available(market: Dictionary) -> Dictionary:
    var result := {}
    var verified: bool = market.get("status") == "ok"
    for report in Scouting.from_market(market)["reports"]:
        if str(report["report_id"]).begins_with("catalog:"):
            result[report["report_id"]] = report
    for person in market.get("people", []):
        var key: String = "person:" + person["person_id"]
        result[key] = {"report_id": key, "name": person["name"], "specialty": person["specialty"],
            "profile_source": "observed_identity", "profession": person["legacy_role"] if verified else null,
            "status": ("employed" if person["employment"] == "observed_active" else "unassigned") if verified else "unknown",
            "observations": [{"person_id": person["person_id"], "origin_team_key": person["origin_team_key"],
                "employment": person["employment"] if verified else "unknown",
                "employer_team_key": person["employer_team_key"] if verified else null}],
            "unknown_fields": Scouting.UNKNOWN_FIELDS.duplicate()}
    return result

static func project(state: Dictionary, market: Dictionary) -> Dictionary:
    var saved: Variant = ledger(state)
    var result := {"schema": SCHEMA, "read_only": true, "status": "ok" if saved != null else "blocked",
        "market_status": market.get("status","blocked"), "targets": [], "entries": []}
    if saved == null:
        return result
    result["targets"] = saved["targets"]
    var reports := available(market)
    for target in saved["targets"]:
        var entry: Dictionary = reports.get(target, {"report_id":target,"name":null,"specialty":null,
            "status":"unknown","profile_source":"unavailable","observations":[]}).duplicate(true)
        entry["target_kind"] = "catalog" if target.begins_with("catalog:") else "person"
        entry["resolved"] = reports.has(target)
        result["entries"].append(entry)
    return result

static func plan(state: Dictionary, market: Dictionary, target: String, follow: bool) -> Dictionary:
    var saved: Variant = ledger(state)
    if saved == null:
        return {"changed":false,"ok":false,"message":"Lista de acompanhamento indisponível."}
    var targets: Array = saved["targets"]
    if follow == targets.has(target):
        return {"changed":false,"ok":true,"message":"Acompanhamento já atualizado."}
    if follow:
        if market.get("status") != "ok" or not _valid_target(target) or not available(market).has(target):
            return {"changed":false,"ok":false,"message":"Alvo não confirmado para acompanhamento."}
        targets.append(target)
    else:
        targets.erase(target)
    targets.sort()
    return {"changed":true,"ok":true,"ledger":saved,"message":"Acompanhamento atualizado."}
