extends RefCounted
## Bridge 0.5: observed cross-team market, not a second contract authority.
## No persistence, RNG, new hiring route or inferred historical identity.
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const SCHEMA := 1

static func project(teams: Dictionary) -> Dictionary:
    var out := {"schema": SCHEMA, "status": "ok", "read_only": true,
        "scope": "observed_garage_teams", "global_hiring_enabled": false,
        "people": [], "candidates": [], "diagnostics": []}
    var diagnostics: Array = out["diagnostics"]
    var roles_by_catalog := {}
    var ids_by_catalog := {}
    var active_counts := {}
    for role in Market.ROLES:
        for candidate in Market.MARKET[role]:
            roles_by_catalog[candidate["id"]] = role
            ids_by_catalog[candidate["id"]] = []
            active_counts[candidate["id"]] = 0
    var team_keys: Array[String] = []
    for key in teams:
        if not key is String or str(key).strip_edges().is_empty():
            diagnostics.append({"team_key": null, "reason": "invalid_team_key"})
        else:
            team_keys.append(key)
    team_keys.sort()
    for team in team_keys:
        var raw: Variant = teams[team]
        if not raw is Dictionary:
            diagnostics.append({"team_key": team, "reason": "invalid_team_state"})
            continue
        var identity := Identity.project(team, raw)
        if identity["status"] != "ok":
            diagnostics.append({"team_key": team, "reason": "identity_blocked",
                "details": identity["diagnostics"].duplicate(true)})
            continue
        var people: Dictionary = identity["registry"]["persons"]
        var active: Dictionary = identity["active_by_role"]
        var employment := {}
        for role in active:
            employment[active[role]] = role
        var ids := people.keys()
        ids.sort()
        for id in ids:
            var person: Dictionary = people[id]
            var catalog: String = person["legacy_catalog_id"]
            var employed: bool = employment.has(id)
            var current_role: String = str(employment.get(id, ""))
            if employed and roles_by_catalog.has(catalog) and roles_by_catalog[catalog] != current_role:
                diagnostics.append({"team_key": team, "reason": "catalog_role_mismatch",
                    "person_id": id})
            out["people"].append({"person_id": id, "origin_team_key": person["origin_team_key"],
                "legacy_catalog_id": catalog, "name": person.get("name", null),
                "specialty": person.get("specialty", null),
                "employment": "observed_active" if employed else "observed_unassigned",
                "employer_team_key": team if employed else null,
                "legacy_role": current_role if employed else null})
            if ids_by_catalog.has(catalog):
                ids_by_catalog[catalog].append(id)
                if employed:
                    active_counts[catalog] += 1
    if not diagnostics.is_empty():
        out["status"] = "blocked"
    for role in Market.ROLES:
        for candidate in Market.MARKET[role]:
            var catalog: String = candidate["id"]
            var observed: Array = ids_by_catalog[catalog]
            observed.sort()
            var status := "unobserved"
            if out["status"] != "ok":
                status = "unknown"
            elif observed.size() > 1:
                status = "ambiguous_legacy"
            elif observed.size() == 1:
                status = "employed" if active_counts[catalog] == 1 else "unassigned"
            out["candidates"].append({"catalog_id": catalog, "legacy_role": role,
                "name": candidate["name"], "specialty": candidate["specialty"],
                "status": status, "observed_person_ids": observed.duplicate(),
                "observed_active_count": active_counts[catalog]})
    return out
