extends SceneTree
const Bridge = preload("res://scripts/core/staff_architecture_bridge.gd")
var passed := 0
var failed := 0
func check(value: bool, label: String) -> void:
    if value:
        passed += 1
        print("PASS ", label)
    else:
        failed += 1
        printerr("FAIL ", label)
func _initialize() -> void:
    var team := {"budget": 12000000, "staff_roster": {
        "Engenheiro": {"id":"eng_b", "name":"Clara Ferreira", "skill":78,
            "salary":105000, "remaining_gps":8, "hired_serial":1, "hired_round":0,
            "role":"Engenheiro", "specialty":"Pneus e KERS", "personality":"Investigativa", "style":"Dados", "trait":"prudente", "morale":70, "energy":78, "trust":65},
        "Estrategista": {"id":"est_b", "name":"Miguel Torres", "skill":76,
            "salary":95000, "remaining_gps":5, "role":"Estrategista"}},
        "staff_payroll_keys":{"1_r01_Estrategista":95000},
        "staff_soul":{"relations":{"Engenheiro|Estrategista":48}}}
    var before := team.duplicate(true)
    var view := Bridge.project("fixture_team", team)
    var slots: Array = view["slots"]
    check(view["schema"] == 1 and view["read_only"], "schema and read-only flag")
    check(slots.size() == 7, "four legacy plus three unsupported slots")
    check(view["team_key"] == "fixture_team", "team scope preserved")
    check(slots[0]["person"]["id"] == "est_b", "legacy strategist identity")
    check(slots[1]["person"]["id"] == "eng_b", "legacy engineer identity")
    check(slots[1]["assignment"] == "team", "no invented car assignment")
    check(slots[1]["person"]["name"] == "Clara Ferreira", "name parity")
    check(slots[1]["person"]["specialty"] == "Pneus e KERS", "specialty parity")
    check(slots[1]["person"]["personality"] == "Investigativa", "personality parity")
    check(slots[1]["contract"]["salary"] == 105000, "salary parity")
    check(slots[1]["contract"]["remaining_gps"] == 8, "duration parity")
    check(slots[1]["contract"]["hired_serial"] == 1 and slots[1]["contract"]["hired_round"] == 0, "hiring coordinates parity")
    check(not slots[1]["person"].has("skill") and not slots[1]["person"].has("morale") and not slots[1]["person"].has("energy") and not slots[1]["person"].has("trust"), "abstract ratings excluded")
    check(not slots[0]["person"].has("personality"), "unknown descriptions not fabricated")
    check(slots[2]["status"] == "vacant" and slots[3]["status"] == "vacant", "vacancies accurately reported")
    for i in range(4,7):
        check(slots[i]["status"] == "not_supported" and slots[i]["person"] == null, "planned slot %d stays unsupported" % i)
    check(slots[4]["assignment"] != slots[5]["assignment"], "separate planned car positions")
    check(team == before, "entire original state unchanged")
    check(view == Bridge.project("fixture_team", team), "deterministic projection")
    slots[1]["person"]["name"] = "changed"
    slots[1]["contract"]["salary"] = 0
    check(team == before, "no alias from returned person or contract")
    var empty := Bridge.project("fixture_team", {"staff_roster":{}})
    check(empty["slots"][0]["status"] == "vacant", "valid empty roster")
    var missing := Bridge.project("fixture_team", {})
    check(missing["slots"][0]["status"] == "unknown", "missing roster not vacancy")
    check(missing["diagnostics"].has("missing_or_invalid_roster"), "missing roster diagnostic")
    var broken := Bridge.project("fixture_team", {"staff_roster":[]})
    check(broken["slots"][1]["status"] == "unknown", "wrong roster type")
    var invalid := Bridge.project("fixture_team", {"staff_roster":{"Engenheiro": 5}})
    check(invalid["slots"][1]["status"] == "unknown", "invalid contract fail closed")
    var no_id := Bridge.project("fixture_team", {"staff_roster":{"Engenheiro":{"name":"X"}}})
    check(no_id["diagnostics"].has("invalid_contract:Engenheiro"), "missing id detected")
    var mismatch := Bridge.project("fixture_team", {"staff_roster":{"Engenheiro":{"id":"eng_b","role":"Estrategista"}}})
    check(mismatch["diagnostics"].has("role_mismatch:Engenheiro"), "inconsistent role detected")
    var dup := Bridge.project("fixture_team", {"staff_roster":{"Engenheiro":{"id":"x"},"Estrategista":{"id":"x"}}})
    check(dup["slots"][0]["person"] == null and dup["slots"][1]["person"] == null, "duplicate identity not projected twice")
    check(dup["diagnostics"].size() == 2, "both duplicate roles diagnosed")
    var unknown := Bridge.project("fixture_team", {"staff_roster":{"z":{},"a":{}}})
    check(unknown["diagnostics"] == ["unsupported_role:a","unsupported_role:z"], "unknown roles reported in stable order")
    check(Bridge.project("", {"staff_roster":{}})["diagnostics"].has("missing_team_key"), "missing team scope diagnosed")
    var retired := team.duplicate(true)
    retired["staff_roster"].erase("Engenheiro")
    check(Bridge.project("fixture_team", retired)["slots"][1]["status"] == "vacant", "contract removal reflected without writes")
    var other := Bridge.project("other_team", team)
    check(other["team_key"] != view["team_key"] and other["slots"][1]["person"]["id"] == "eng_b", "catalog ID scoped by team")
    print("BRIDGE_QA passed=%d failed=%d" % [passed,failed])
    if failed == 0 and passed == 35:
        print("STAFF_ARCHITECTURE_BRIDGE_PASS")
        quit(0)
    else:
        quit(1)
