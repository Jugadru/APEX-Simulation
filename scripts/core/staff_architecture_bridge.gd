extends RefCounted
## Read-only projection of a normalized Garage team snapshot.
## No persistence, financial transactions, RNG, new ability ratings or engine writes.
## The existing Engenheiro slot is deliberately NOT assigned to either car.
const SCHEMA := 1
const LEGACY_SLOTS := [
    ["Estrategista", "strategist"],
    ["Engenheiro", "legacy_team_engineer"],
    ["Chefe de Mecânica", "chief_mechanic"],
    ["Chefe de Aerodinâmica", "chief_aerodynamics"],
]
const PLANNED_SLOTS := [
    ["race_engineer_car_1", "race_engineer", "car_1"],
    ["race_engineer_car_2", "race_engineer", "car_2"],
    ["performance_engineer", "performance_engineer", "both_cars"],
]
const PUBLIC_TEXT := ["name", "specialty", "personality", "style", "trait"]
const CONTRACT_FIELDS := ["salary", "remaining_gps", "hired_serial", "hired_round"]

static func project(team_key: String, snapshot: Dictionary) -> Dictionary:
    var output := {"schema": SCHEMA, "team_key": team_key, "slots": [],
        "diagnostics": [], "read_only": true}
    var slots: Array = output["slots"]
    var diagnostics: Array = output["diagnostics"]
    var raw: Variant = snapshot.get("staff_roster", null)
    var roster: Dictionary = raw if raw is Dictionary else {}
    var valid_roster: bool = raw is Dictionary
    if team_key.strip_edges().is_empty():
        diagnostics.append("missing_team_key")
    if not valid_roster:
        diagnostics.append("missing_or_invalid_roster")
    var id_counts: Dictionary = {}
    # Do not silently treat unsupported roles as vacant or attach them to a new slot.
    var supported: Array = []
    for spec in LEGACY_SLOTS:
        supported.append(spec[0])
    var unknown_roles: Array[String] = []
    for role in roster:
        if not supported.has(role):
            unknown_roles.append(str(role))
        var contract: Variant = roster[role]
        if contract is Dictionary and contract.get("id") is String:
            var person_id: String = contract["id"]
            if not person_id.strip_edges().is_empty():
                id_counts[person_id] = int(id_counts.get(person_id, 0)) + 1
    unknown_roles.sort()
    for role in unknown_roles:
        diagnostics.append("unsupported_role:" + role)
    for spec in LEGACY_SLOTS:
        var role: String = spec[0]
        var slot := {"slot_id": spec[1], "legacy_role": role,
            "status": "unknown", "person": null, "contract": null,
            "assignment": "team", "supported_by_legacy": true}
        if valid_roster and not roster.has(role):
            slot["status"] = "vacant"
        elif valid_roster:
            var contract: Variant = roster[role]
            if not contract is Dictionary or not contract.get("id") is String or str(contract.get("id", "")).strip_edges().is_empty():
                diagnostics.append("invalid_contract:" + role)
            elif contract.has("role") and contract["role"] != role:
                diagnostics.append("role_mismatch:" + role)
            elif int(id_counts.get(contract["id"], 0)) != 1:
                diagnostics.append("duplicate_person_id:" + role)
            else:
                var person := {"id": contract["id"], "identity_scope": "team_catalog"}
                for field in PUBLIC_TEXT:
                    if contract.get(field) is String and not str(contract[field]).strip_edges().is_empty():
                        person[field] = contract[field]
                var terms := {}
                for field in CONTRACT_FIELDS:
                    var value: Variant = contract.get(field)
                    # JSON reloads integers as floats. Normalize only values that
                    # can be represented exactly; do not invent or clamp terms.
                    if value is int:
                        terms[field] = value
                    elif value is float and is_finite(value) and value == floor(value) and absf(value) < 9007199254740992.0:
                        terms[field] = int(value)
                slot["person"] = person
                slot["contract"] = terms
                slot["status"] = "occupied"
        slots.append(slot)
    for spec in PLANNED_SLOTS:
        slots.append({"slot_id": spec[0], "profession": spec[1],
            "assignment": spec[2], "status": "not_supported", "person": null,
            "contract": null, "supported_by_legacy": false})
    return output
