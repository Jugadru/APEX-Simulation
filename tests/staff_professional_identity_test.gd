extends SceneTree
const Garage = preload("res://scripts/garage.gd")
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
var passed := 0
var failed := 0
var cases := 0
func check(ok: bool, label: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("STAFF_PROFESSIONAL_IDENTITY_FAIL " + label)
func file_bytes(path: String) -> Variant:
    return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
func files(path: String) -> Array:
    return [file_bytes(path),file_bytes(path+".bak"),file_bytes(path+".tmp"),file_bytes(path+".pre0651")]
func identity_of(g, team: String, role: String) -> String:
    return str(g.staff_identity_snapshot(team).active_by_role.get(role,""))
func _initialize() -> void:
    var path := "user://identity_03_qa.json"
    var g := Garage.new(path)
    var blank_files := files(path)
    check(g.staff_identity_snapshot("unknown").status=="blocked", "unknown team flagged")
    check(g.team_data.is_empty() and files(path)==blank_files, "unknown read is nonmutating")
    var ids := {}
    for role in Market.ROLES:
        for candidate in Market.MARKET[role]:
            for team_suffix in ["A|B", "A"]:
                cases += 1
                # Independent career saves, not competing employers of the same person.
                path = "user://identity_03_qa_%d.json" % cases
                g = Garage.new(path)
                var team: String = "%s:%s" % [team_suffix,candidate.id]
                var state := g.get_team(team)
                var before := state.duplicate(true)
                var before_files := files(path)
                check(g.staff_identity_snapshot(team).registry.persons.is_empty(), "empty roster does not invent identity")
                check(state==before and files(path)==before_files, "vacant read leaves files and state untouched")
                var rejected := g.staff_hire_candidate(team,role,"missing",1,0)
                check(rejected.contains("desconhecido") and state==before and files(path)==before_files,"invalid candidate unchanged")
                var hire := g.staff_hire_candidate(team,role,candidate.id,1,0)
                check(hire.contains(candidate.name), "hire succeeds")
                var id := identity_of(g,team,role)
                check(id==Identity.person_id(team,candidate.id) and not ids.has(id), "stable, distinct ID")
                ids[id]=true
                var expected := {"person_id":id,"origin_team_key":team,"legacy_catalog_id":candidate.id,"name":candidate.name,"specialty":candidate.specialty}
                check(state[Identity.KEY].persons[id]==expected,"exact record without contract metrics")
                var budget: int = state.budget
                var saved := state.duplicate(true)
                var save_bytes := files(path)
                var output := g.staff_identity_snapshot(team)
                output.registry.persons[id].name = "mutated returned data"
                output.active_by_role[role] = "wrong"
                check(state==saved and files(path)==save_bytes,"detached snapshot")
                var duplicate := g.staff_hire_candidate(team,role,candidate.id,1,0)
                check(duplicate.contains("já tem") and state==saved and files(path)==save_bytes,"rejected duplicate preserves registry and economics")
                check(g.staff_release(team,role).contains("rescindido"),"release succeeds")
                check(state.budget==budget-int(candidate.salary)*2,"legacy penalty unchanged")
                check(state[Identity.KEY].persons[id]==expected and identity_of(g,team,role).is_empty(),"released identity retained without employment")
                var reloaded := Garage.new(path)
                check(reloaded.staff_identity_snapshot(team).registry.persons[id]==expected,"released identity survives JSON reload")
                check(g.staff_hire_candidate(team,role,candidate.id,2,0).contains(candidate.name),"rehire succeeds")
                check(identity_of(g,team,role)==id and state[Identity.KEY].persons.size()==1,"rehire reuses identity")
                for round_n in range(1,9):
                    var paid := g.staff_settle_round(team,2,round_n)
                    check(paid.paid==candidate.salary,"legacy payroll exact")
                    var stable := state.duplicate(true)
                    var stable_files := files(path)
                    check(g.staff_settle_round(team,2,round_n).paid==0 and state==stable and files(path)==stable_files,"duplicate payroll unchanged")
                check(identity_of(g,team,role).is_empty() and state[Identity.KEY].persons[id]==expected,"expiration retains identity")
                check(Garage.new(path).staff_identity_snapshot(team).registry.persons[id]==expected,"expiration survives reload")
    check(ids.size()==24 and cases==24,"all 12 candidates in independent origin instances")
    check(Identity.person_id("A|B","C")!=Identity.person_id("A","B|C"),"no separator ambiguity")
    check(Identity.person_id("","C").is_empty(),"invalid origin")
    # Legacy save with already-contracted employee and no registry.
    var old_path := "user://identity_legacy_qa.json"
    var old_team := "Legado"
    var person := Market.candidate("Engenheiro","eng_b")
    person.merge({"role":"Engenheiro","remaining_gps":1,"hired_serial":3,"hired_round":0})
    var f := FileAccess.open(old_path,FileAccess.WRITE)
    f.store_string(JSON.stringify({old_team:{"budget":12000000,"levels":{},"staff_roster":{"Engenheiro":person}}}))
    f.close()
    var legacy := Garage.new(old_path)
    var old_bytes := files(old_path)
    var old_state: Dictionary = legacy.team_data.duplicate(true)
    var old_view: Dictionary = legacy.staff_identity_snapshot(old_team)
    var old_id: String = old_view.active_by_role.Engenheiro
    check(old_view.status=="ok" and not old_view.persisted,"old contract projected without migration writes")
    check(legacy.team_data==old_state and files(old_path)==old_bytes,"legacy inspection byte-identical")
    check(legacy.staff_settle_round(old_team,3,1).paid==person.salary,"legacy last payroll")
    var archived := Garage.new(old_path).staff_identity_snapshot(old_team)
    check(archived.persisted and archived.registry.persons.has(old_id) and archived.active_by_role.is_empty(),"legacy departure archived before loss")
    # Unknown future registry is preserved, not overwritten by a normal transaction.
    var corrupt_team := "Corrupt"
    var corrupt := g.get_team(corrupt_team)
    var future := {"schema":99,"persons":{"unknown":{"opaque":true}}}
    corrupt[Identity.KEY]=future.duplicate(true)
    g.save()
    check(g.staff_identity_snapshot(corrupt_team).diagnostics.has("invalid_identity_registry"),"future schema blocked")
    check(g.staff_hire_candidate(corrupt_team,"Engenheiro","eng_a",1,0).contains("indisponível") and corrupt.staff_roster.is_empty(),"05.1 blocks new hire on unknown schema")
    check(corrupt[Identity.KEY]==future,"unsupported registry preserved")
    # JSON.parse_string converts every number to float. Compare against the
    # exact parsed representation of the original opaque payload (no filtering).
    check(Garage.new(path).team_data[corrupt_team][Identity.KEY]==JSON.parse_string(JSON.stringify(future)),"unsupported registry persists")
    var weird := {"staff_roster":{"Engenheiro":{"id":"x","name":"A"},"Estrategista":{"id":"x","name":"B"}}}
    check(Identity.project("T",weird).status=="blocked","duplicate legacy roster not merged")
    var original := {"staff_roster":{"Engenheiro":{"id":"x","name":"A"}}}
    var first := Identity.project("T",original)
    original[Identity.KEY] = first.registry
    original.staff_roster.Engenheiro.name="B"
    var copy := original.duplicate(true)
    var conflict := Identity.project("T",original)
    check(conflict.status=="blocked" and conflict.active_by_role.is_empty() and original==copy,"conflict does not overwrite identity")
    check(Identity.retained_registry("T",conflict,original)==null,"blocked transition never writes")
    print("STAFF_PROFESSIONAL_IDENTITY_RESULT passed=",passed," failed=",failed," cases=",cases)
    if failed==0 and cases==24 and passed==784:
        print("STAFF_PROFESSIONAL_IDENTITY_PASS")
        quit(0)
    else:
        quit(1)
