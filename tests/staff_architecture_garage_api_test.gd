extends SceneTree
## Direct public-API smoke test; no copied runtime module in the repository.
const Garage = preload("res://scripts/garage.gd")
var checks := 0
var failures := 0
func verify(ok: bool, label: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        printerr("STAFF_ARCHITECTURE_GARAGE_API_FAIL " + label)
func bytes(path: String) -> Variant:
    return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
func files(path: String) -> Array:
    return [bytes(path), bytes(path+".bak"), bytes(path+".pre0651"), bytes(path+".tmp")]
func _initialize() -> void:
    var path := "user://staff_architecture_api_qa.json"
    var g := Garage.new(path)
    var initial := g.team_data.duplicate(true)
    var initial_files := files(path)
    var missing := g.staff_organization_snapshot("unknown")
    verify(g.team_data == initial, "unknown team not created")
    verify(files(path) == initial_files, "unknown team no writes")
    verify(missing.diagnostics.has("missing_or_invalid_roster"), "unknown roster diagnosed")
    var team := "QA Atlantic"
    g.get_team(team)
    g.staff_hire_candidate(team,"Engenheiro","eng_b",1,0)
    var before := g.team_data.duplicate(true)
    var before_files := files(path)
    var view := g.staff_organization_snapshot(team)
    verify(view.slots.size()==7, "seven slots")
    verify(view.slots[1].person.id=="eng_b", "legacy engineer identity")
    verify(view.slots[1].contract.salary==105000, "contract salary")
    for i in range(4,7):
        verify(view.slots[i].status=="not_supported" and view.slots[i].person==null, "planned slot inactive")
    verify(view==g.staff_organization_snapshot(team), "deterministic read")
    verify(g.team_data==before and files(path)==before_files, "state and save untouched")
    view.slots[1].person.name="modified output"
    view.slots[1].contract.salary=0
    verify(g.team_data==before and files(path)==before_files, "projection detached")
    var reload := Garage.new(path)
    verify(reload.staff_organization_snapshot(team)==g.staff_organization_snapshot(team), "save reload parity")
    g.staff_release(team,"Engenheiro")
    verify(g.staff_organization_snapshot(team).slots[1].status=="vacant", "release reflected")
    print("STAFF_ARCHITECTURE_GARAGE_API checks=",checks," failures=",failures)
    if failures==0 and checks==14:
        print("STAFF_ARCHITECTURE_GARAGE_API_PASS")
        quit(0)
    else:
        quit(1)
