extends SceneTree
## Behavioral fingerprint captured against the unmodified 0.6.5.0 ZIP.
## Includes returned messages and all historical state after each public operation.
## Newer factory state is independently checked for exact immutability.
const Garage = preload("res://scripts/garage.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Soul = preload("res://scripts/core/staff_soul_0650.gd")
const EXPECTED_PATH := "res://tests/staff_refactor_expected.sha256"
var snapshots: Array[String] = []
var factory_before: Dictionary = {}
var factory_checks: int = 0
var factory_failures: int = 0
var expected_people: Dictionary = {}
var identity_checks: int = 0
var identity_failures: int = 0

func check_identity(game, team: String) -> void:
    var state: Dictionary = game.team_data[team]
    for contract in state["staff_roster"].values():
        var id: String = "apex:legacy:v1:" + JSON.stringify([team, contract["id"]]).sha256_text()
        if not expected_people.has(id):
            expected_people[id] = {"person_id":id, "origin_team_key":team, "legacy_catalog_id":contract["id"], "name":contract["name"], "specialty":contract["specialty"]}
    identity_checks += 1
    if state.get("staff_identity_registry", {"schema":1,"persons":{}}) != {"schema":1,"persons":expected_people}:
        identity_failures += 1
        printerr("STAFF_REFACTOR_IDENTITY_FAIL: registry differs from observed contract history: " + team)


func check_factory(game, team: String) -> void:
    var state: Dictionary = game.team_data[team]
    factory_checks += 1
    if not state.has("component_inventory") or not state.has("workshop") or state["component_inventory"] != factory_before["component_inventory"] or state["workshop"] != factory_before["workshop"]:
        factory_failures += 1
        printerr("STAFF_REFACTOR_FACTORY_FAIL: staff operation changed factory state: " + team)

func record(game, team: String, result: Variant) -> void:
    check_factory(game, team)
    check_identity(game, team)
    # The pinned 0.6.5.0 digest predates these two modules. Retain all
    # other fields and verify the two newer fields exactly, above and below.
    # Identity is also new; independently check the complete registry above.
    var historical: Dictionary = game.team_data.duplicate(true)
    for state in historical.values():
        state.erase("component_inventory")
        state.erase("workshop")
        state.erase("staff_identity_registry")
    snapshots.append(JSON.stringify({"result": result, "state": historical}, "", true))
    snapshots.append(JSON.stringify(game.staff_soul_summary(team), "", true))
    snapshots.append(JSON.stringify(game.staff_soul_relations(team), "", true))
    check_factory(game, team)
    check_identity(game, team)

func _initialize() -> void:
    var game = Garage.new()
    game.team_data = {}
    for action in ["briefing", "recovery", "integration"]:
        for position in [1, 3, 4, 10, 11, 22]:
            for candidate_index in range(3):
                var team: String = "%s_%d_%d" % [action, position, candidate_index]
                expected_people = {}
                var state: Dictionary = game.get_team(team)
                factory_before = {"component_inventory":state["component_inventory"].duplicate(true), "workshop":state["workshop"].duplicate(true)}
                record(game, team, game.staff_hire_candidate(team, "invalid", "invalid"))
                for role in Market.ROLES:
                    var candidate_id: String = str(Market.MARKET[role][candidate_index]["id"])
                    record(game, team, game.staff_hire_candidate(team, role, candidate_id, 2, 2))
                    record(game, team, game.staff_hire_candidate(team, role, candidate_id, 2, 2))
                    snapshots.append(Soul.staff_voice(state["staff_roster"][role]))
                record(game, team, game.staff_settle_round(team, 0, 0))
                record(game, team, game.staff_settle_round(team, 2, 2))
                record(game, team, game.staff_soul_settle_round(team, 2, 2, position))
                for round_number in range(3, 12):
                    record(game, team, game.staff_soul_action(team, action, 2, round_number, 20))
                    record(game, team, game.staff_soul_action(team, action, 2, round_number, 20))
                    record(game, team, game.staff_soul_settle_round(team, 2, round_number, position))
                    record(game, team, game.staff_soul_settle_round(team, 2, round_number, position))
                    record(game, team, game.staff_settle_round(team, 2, round_number))
                    record(game, team, game.staff_settle_round(team, 2, round_number))
                state["budget"] = 0
                record(game, team, game.staff_hire_candidate(team, "Engenheiro", "eng_a", 3, 0))
                state["budget"] = 12000000
                record(game, team, game.staff_hire_candidate(team, "Engenheiro", "eng_a", 3, 0))
                state["budget"] = 0
                record(game, team, game.staff_release(team, "Engenheiro"))
                record(game, team, game.staff_soul_action(team, action, 3, 1, 20))
                state["budget"] = 12000000
                record(game, team, game.staff_release(team, "Engenheiro"))
                record(game, team, game.staff_release(team, "Engenheiro"))
                game.team_data.clear()
    var digest: String = "\n".join(snapshots).sha256_text()
    print("STAFF_REFACTOR_FINGERPRINT ", digest, " snapshots=", snapshots.size())
    print("STAFF_REFACTOR_FACTORY_CHECKS ", factory_checks, " failures=", factory_failures)
    print("STAFF_REFACTOR_IDENTITY_CHECKS ", identity_checks, " failures=", identity_failures)
    if factory_failures != 0 or identity_failures != 0 or identity_checks != 7776:
        quit(1)
        return
    if OS.get_cmdline_user_args().has("--capture"):
        quit(0)
        return
    var expected: String = FileAccess.get_file_as_string(EXPECTED_PATH).strip_edges()
    if digest != expected:
        printerr("STAFF_REFACTOR_PARITY_FAIL: state/messages differ from original ZIP")
        quit(1)
        return
    print("STAFF_REFACTOR_PARITY_PASS")
    quit(0)
