extends RefCounted
## Read-only scouting dossiers from the authoritative observed market.
## Catalogue declarations are not measured performance; unknown is not a score.
const MarketIndex = preload("res://scripts/core/staff_human_market_index.gd")
const SCHEMA := 1
const UNKNOWN_FIELDS := ["performance", "potential", "personality", "ambitions", "willingness", "career_timeline"]

static func project(teams: Dictionary) -> Dictionary:
    return from_market(MarketIndex.project(teams))

static func from_market(market: Dictionary) -> Dictionary:
    var verified: bool = market.get("status") == "ok"
    var result := {"schema": SCHEMA, "read_only": true, "status": "ok" if verified else "blocked",
        "scope": "observed_garage_teams", "reports": []}
    var indexed := {}
    var covered := {}
    for person in market.get("people", []):
        indexed[person["person_id"]] = person
    for candidate in market.get("candidates", []):
        var records := []
        for id in candidate["observed_person_ids"]:
            if indexed.has(id):
                records.append(_observation(indexed[id], verified))
                covered[id] = true
        result["reports"].append({"report_id": "catalog:" + candidate["catalog_id"],
            "name": candidate["name"], "specialty": candidate["specialty"],
            "profession": candidate["legacy_role"], "profile_source": "catalog_declaration",
            "status": candidate["status"] if verified else "unknown",
            "observations": records, "unknown_fields": UNKNOWN_FIELDS.duplicate()})
    var extra := indexed.keys()
    extra.sort()
    for id in extra:
        if covered.has(id):
            continue
        var person: Dictionary = indexed[id]
        result["reports"].append({"report_id": "person:" + id,
            "name": person["name"], "specialty": person["specialty"],
            "profession": person["legacy_role"] if verified else null,
            "profile_source": "observed_identity",
            "status": "observed_only" if verified else "unknown",
            "observations": [_observation(person, verified)], "unknown_fields": UNKNOWN_FIELDS.duplicate()})
    return result

static func _observation(person: Dictionary, verified: bool) -> Dictionary:
    return {"person_id": person["person_id"], "origin_team_key": person["origin_team_key"],
        "name": person["name"], "specialty": person["specialty"],
        "source": "observed_identity", "employment_source": "garage_roster" if verified else "unverified",
        "employment": person["employment"] if verified else "unknown",
        "employer_team_key": person["employer_team_key"] if verified else null}
