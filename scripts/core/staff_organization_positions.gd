extends RefCounted
## Bridge 0.4: structural projection, not a new employment or command authority.
## Stable position keys belong to the organization, never to its occupants.
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
const Bridge = preload("res://scripts/core/staff_architecture_bridge.gd")
const SCHEMA := 1
const DEPARTMENTS := ["direction", "technical", "competition", "operations", "management"]
# key, profession, department, scope, proposed supervisor, legacy role, label, responsibility
const POSITIONS := [
    ["team_principal", "team_principal", "direction", "team", "", "", "Chefe de equipe", "Direção geral"],
    ["technical_director", "technical_director", "technical", "team", "team_principal", "", "Diretor técnico", "Direção de desenvolvimento"],
    ["chief_designer", "chief_designer", "technical", "team", "technical_director", "", "Projetista-chefe", "Integração de projetos"],
    ["chief_aerodynamics", "chief_aerodynamics", "technical", "team", "technical_director", "Chefe de Aerodinâmica", "Chefe de aerodinâmica", "Desenvolvimento aerodinâmico"],
    ["vehicle_dynamics", "vehicle_dynamics", "technical", "team", "technical_director", "", "Engenheiro de dinâmica", "Análise de dinâmica veicular"],
    ["sporting_director", "sporting_director", "competition", "team", "team_principal", "", "Diretor esportivo", "Operação esportiva e regulamento"],
    ["chief_track_engineer", "chief_track_engineer", "competition", "both_cars", "technical_director", "", "Engenheiro-chefe de pista", "Coordenação técnica de pista"],
    ["legacy_team_engineer", "legacy_engineer", "competition", "team", "", "Engenheiro", "Engenheiro (legado)", "Função genérica existente, sem atribuição por carro"],
    ["race_engineer_car_1", "race_engineer", "competition", "car_1", "technical_director", "", "Engenheiro de corrida — carro 1", "Interface técnica do carro 1"],
    ["race_engineer_car_2", "race_engineer", "competition", "car_2", "technical_director", "", "Engenheiro de corrida — carro 2", "Interface técnica do carro 2"],
    ["performance_engineer", "performance_engineer", "competition", "both_cars", "technical_director", "", "Engenheiro de performance", "Investigar dados dos dois carros"],
    ["strategist", "strategist", "competition", "team", "sporting_director", "Estrategista", "Estrategista", "Estratégia de corrida"],
    ["chief_mechanic", "chief_mechanic", "operations", "team", "team_principal", "Chefe de Mecânica", "Chefe de mecânica", "Coordenação da garagem"],
    ["production_chief", "production_chief", "operations", "team", "technical_director", "", "Chefe de produção", "Planejamento de fabricação"],
    ["reliability_engineer", "reliability_engineer", "operations", "team", "technical_director", "", "Responsável por confiabilidade", "Investigar falhas"],
    ["logistics", "logistics", "operations", "team", "sporting_director", "", "Coordenação de logística", "Movimentação e disponibilidade de recursos"],
    ["finance_director", "finance_director", "management", "team", "team_principal", "", "Diretor financeiro", "Planejamento financeiro"],
    ["commercial_director", "commercial_director", "management", "team", "team_principal", "", "Diretor comercial", "Parcerias e patrocínios"],
    ["scouting", "scouting", "management", "team", "team_principal", "", "Recrutamento", "Investigação de profissionais"],
    ["academy", "academy", "management", "team", "team_principal", "", "Academia de pilotos", "Formação de talentos"],
]

static func position_id(team_key: String, key: String) -> String:
    if team_key.strip_edges().is_empty() or key.is_empty():
        return ""
    return "apex:position:v1:" + JSON.stringify([team_key, key]).sha256_text()

static func project(team_key: String, snapshot: Dictionary) -> Dictionary:
    var identity := Identity.project(team_key, snapshot)
    var legacy := Bridge.project(team_key, snapshot)
    var ok: bool = identity["status"] == "ok"
    var result := {"schema": SCHEMA, "team_key": team_key,
        "status": "ok" if ok else "blocked", "read_only": true,
        "hierarchy_status": "proposed", "departments": DEPARTMENTS.duplicate(),
        "positions": [], "diagnostics": identity["diagnostics"].duplicate(true)}
    var by_role := {}
    for slot in legacy["slots"]:
        if slot["supported_by_legacy"]:
            by_role[slot["legacy_role"]] = slot
    for spec in POSITIONS:
        var key: String = spec[0]
        var role: String = spec[5]
        var planned: bool = role.is_empty()
        var item := {"position_key": key, "position_id": position_id(team_key, key),
            "profession": spec[1], "department": spec[2], "scope": spec[3],
            "proposed_reports_to": position_id(team_key, spec[4]),
            "legacy_role": role, "label": spec[6], "responsibility": spec[7],
            "status": "not_supported" if planned else "unknown",
            "person_id": null, "person": null, "contract": null,
            "legacy_hiring_supported": not planned,
            "authority_source": "none" if planned else "existing_legacy_system",
            "new_command_grants": []}
        if not planned and ok:
            var slot: Dictionary = by_role[role]
            item["status"] = slot["status"]
            if slot["status"] == "occupied":
                var id: String = identity["active_by_role"][role]
                item["person_id"] = id
                item["person"] = identity["registry"]["persons"][id].duplicate(true)
                item["contract"] = slot["contract"].duplicate(true)
        result["positions"].append(item)
    return result
