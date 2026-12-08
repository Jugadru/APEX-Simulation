extends RefCounted
## Bridge 0.5.1: observed cross-team market, not a second contract authority.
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
    var observed_people := {}
    var origin_seen := {}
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
            var row := {"person_id": id, "origin_team_key": person["origin_team_key"],
                "legacy_catalog_id": catalog, "name": person.get("name", null),
                "specialty": person.get("specialty", null),
                "employment": "observed_active" if employed else "observed_unassigned",
                "employer_team_key": team if employed else null,
                "legacy_role": current_role if employed else null}
            if team == person["origin_team_key"]:
                origin_seen[id] = true
            if observed_people.has(id):
                var prior: Dictionary = observed_people[id]
                for field in ["origin_team_key", "legacy_catalog_id", "name", "specialty"]:
                    if prior[field] != row[field]:
                        diagnostics.append({"team_key":team,"reason":"transfer_profile_conflict","person_id":id})
                if employed and prior["employment"] == "observed_active":
                    diagnostics.append({"team_key":team,"reason":"multiple_active_employers","person_id":id})
                elif employed:
                    prior["employment"] = row["employment"]
                    prior["employer_team_key"] = team
                    prior["legacy_role"] = current_role
            else:
                observed_people[id] = row
                out["people"].append(row)
                if ids_by_catalog.has(catalog):
                    ids_by_catalog[catalog].append(id)
            if employed and active_counts.has(catalog):
                active_counts[catalog] += 1
    for id in observed_people:
        if not origin_seen.has(id):
            diagnostics.append({"team_key":null,"reason":"missing_origin_record","person_id":id})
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
    out["global_hiring_enabled"] = out["status"] == "ok"
    return out

## Conservative decision for the existing Garage hire command.
static func hiring_plan(teams: Dictionary, team_key: String, role: String, candidate: Dictionary) -> Dictionary:
    var denied := {"allowed":false,"origin_team_key":"","message":"Mercado indisponível: registros profissionais inconsistentes."}
    if team_key.strip_edges().is_empty():
        return denied
    var market := project(teams)
    if market["status"] != "ok":
        return denied
    for row in market["candidates"]:
        if row["catalog_id"] != candidate.get("id") or row["legacy_role"] != role:
            continue
        match row["status"]:
            "unobserved":
                return {"allowed":true,"origin_team_key":team_key,"message":""}
            "employed":
                denied["message"] = "Profissional já possui contrato ativo."
            "ambiguous_legacy":
                denied["message"] = "Identidades legadas ambíguas: contratação indisponível."
            "unassigned":
                for person in market["people"]:
                    if person["person_id"] == row["observed_person_ids"][0]:
                        if person["name"] == candidate.get("name") and person["specialty"] == candidate.get("specialty"):
                            return {"allowed":true,"origin_team_key":person["origin_team_key"],"message":""}
                        denied["message"] = "Perfil profissional divergente: contratação indisponível."
    return denied
