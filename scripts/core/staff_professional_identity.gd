extends RefCounted
## Bridge 0.3 candidate: durable identity of legacy catalog instances.
## Origin is immutable, NOT a current employer or a global historical person.
## No clocks, RNG, employment authority, economic/physical effects or save I/O.
const Bridge = preload("res://scripts/core/staff_architecture_bridge.gd")
const KEY := "staff_identity_registry"
const SCHEMA := 1
const TRANSFER_SCHEMA := 2
const ORIGIN_FIELD := "staff_identity_origin_team_key"
const PREFIX := "apex:legacy:v1:"
const TEXT_FIELDS := ["name", "specialty"]

static func person_id(origin_team_key: String, legacy_catalog_id: String) -> String:
    if origin_team_key.strip_edges().is_empty() or legacy_catalog_id.strip_edges().is_empty():
        return ""
    return PREFIX + JSON.stringify([origin_team_key, legacy_catalog_id]).sha256_text()

static func empty_registry() -> Dictionary:
    return {"schema": SCHEMA, "persons": {}}

static func _valid_schema(value: Variant) -> bool:
    return (value is int or value is float) and (value == SCHEMA or value == TRANSFER_SCHEMA)

static func _valid_registry(raw: Variant, origin: String) -> bool:
    if not raw is Dictionary or raw.size() != 2 or not _valid_schema(raw.get("schema")) or not raw.get("persons") is Dictionary:
        return false
    for id in raw["persons"]:
        var entry: Variant = raw["persons"][id]
        if not id is String or not entry is Dictionary:
            return false
        if not entry.get("legacy_catalog_id") is String or not entry.get("origin_team_key") is String:
            return false
        if (raw["schema"] == SCHEMA and entry["origin_team_key"] != origin) or entry.get("person_id") != id or person_id(entry["origin_team_key"], entry["legacy_catalog_id"]) != id or str(id).is_empty():
            return false
        for field in entry:
            if not field in ["person_id", "origin_team_key", "legacy_catalog_id"] + TEXT_FIELDS:
                return false
            if not entry[field] is String or str(entry[field]).strip_edges().is_empty():
                return false
    return true

static func project(origin: String, snapshot: Dictionary) -> Dictionary:
    var result := {"schema": SCHEMA, "status": "ok", "registry": empty_registry(), "active_by_role": {}, "diagnostics": [], "persisted": snapshot.has(KEY)}
    if snapshot.has(KEY):
        if not _valid_registry(snapshot[KEY], origin):
            result["status"] = "blocked"
            result["diagnostics"].append("invalid_identity_registry")
            return result
        result["registry"] = snapshot[KEY].duplicate(true)
        result["registry"]["schema"] = int(snapshot[KEY]["schema"])
    var view := Bridge.project(origin, snapshot)
    if not view["diagnostics"].is_empty():
        result["status"] = "blocked"
        result["diagnostics"] = view["diagnostics"].duplicate(true)
        return result
    var people: Dictionary = result["registry"]["persons"]
    for slot in view["slots"]:
        if slot["status"] != "occupied":
            continue
        var p: Dictionary = slot["person"]
        var contract: Dictionary = snapshot["staff_roster"][slot["legacy_role"]]
        var source: Variant = contract.get(ORIGIN_FIELD, origin)
        if not source is String or str(source).strip_edges().is_empty():
            result["status"] = "blocked"
            result["diagnostics"].append("invalid_transfer_origin:" + slot["legacy_role"])
            continue
        var source_key: String = source
        if source_key != origin:
            result["registry"]["schema"] = TRANSFER_SCHEMA
        var id := person_id(source_key, p["id"])
        var entry: Dictionary = people.get(id, {"person_id": id, "origin_team_key": source_key, "legacy_catalog_id": p["id"]}).duplicate(true)
        for field in TEXT_FIELDS:
            if not p.has(field):
                continue
            if entry.has(field) and entry[field] != p[field]:
                result["status"] = "blocked"
                result["diagnostics"].append("identity_profile_conflict:" + id + ":" + field)
            elif not entry.has(field):
                entry[field] = p[field]
        people[id] = entry
        result["active_by_role"][slot["legacy_role"]] = id
    # Never advertise partially reconciled data as authoritative.
    if result["status"] != "ok":
        result["registry"] = snapshot[KEY].duplicate(true) if snapshot.has(KEY) else empty_registry()
        result["active_by_role"] = {}
    return result

static func retained_registry(origin: String, before: Dictionary, after_state: Dictionary) -> Variant:
    # Pure proposal, called only after a successful legacy contract transaction.
    # Preserve departures by carrying forward the pre-transaction projection.
    if before.get("status") != "ok" or not _valid_registry(before.get("registry"), origin):
        return null
    var staged := after_state.duplicate()
    staged[KEY] = before["registry"]
    var after := project(origin, staged)
    if after["status"] != "ok" or after["registry"]["persons"].is_empty():
        return null
    return after["registry"]
