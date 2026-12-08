extends SceneTree
const Garage = preload("res://scripts/garage.gd")
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Index = preload("res://scripts/core/staff_human_market_index.gd")
const Contracts = preload("res://scripts/core/staff_contracts.gd")
class FailingGarage extends Garage:
    var fail_save := false
    func save() -> bool:
        return false if fail_save else super.save()

var passed := 0
var failed := 0
var cases := 0

func check(ok: bool, reason: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("STAFF_EXCLUSIVITY_051_FAIL " + reason)

func bytes(path: String) -> Array:
    var result := []
    for suffix in ["", ".bak", ".tmp", ".pre0651"]:
        result.append(FileAccess.get_file_as_bytes(path+suffix) if FileAccess.file_exists(path+suffix) else null)
    return result

func row(view: Dictionary, catalog: String) -> Dictionary:
    for candidate in view.candidates:
        if candidate.catalog_id == catalog:
            return candidate
    return {}

func holder(g, team: String, role: String) -> String:
    return str(g.staff_identity_snapshot(team).active_by_role.get(role,""))

func unchanged(g, original: Dictionary, path: String, original_bytes: Array, reason: String) -> void:
    check(g.team_data==original and bytes(path)==original_bytes,reason)

func _initialize() -> void:
    for role in Market.ROLES:
        for c in Market.MARKET[role]:
            cases += 1
            var path := "user://exclusivity_051_%d.json" % cases
            var g := FailingGarage.new(path)
            var origin := "Z-origin"
            var destination := "A-destination"
            var third := "M-third"
            var catalog: String = c.id
            var person: String = "apex:legacy:v1:" + JSON.stringify([origin,catalog]).sha256_text()
            var origin_state := g.get_team(origin)
            var dest_state := g.get_team(destination)
            var before_budget: int = origin_state.budget
            check(g.staff_hire_candidate(origin,role,catalog,1,0).contains(c.name),"first hire")
            check(holder(g,origin,role)==person and origin_state.budget==before_budget-int(c.signing),"original ID and signing")
            var before := g.team_data.duplicate(true)
            var before_bytes := bytes(path)
            check(g.staff_hire_candidate(destination,role,catalog,1,0).contains("contrato ativo"),"employed rejection")
            unchanged(g,before,path,before_bytes,"employed rejection immutable")
            check(g.staff_hire_candidate("never-created",role,catalog,1,0).contains("contrato ativo") and not g.team_data.has("never-created"),"no team creation on rejection")
            check(g.staff_release(origin,role).contains("rescindido"),"release")
            check(row(g.staff_human_market_snapshot(),catalog).status=="unassigned","available observed")
            var origin_saved := origin_state.duplicate(true)
            before_budget = dest_state.budget
            before = g.team_data.duplicate(true)
            before_bytes = bytes(path)
            g.fail_save=true
            check(g.staff_hire_candidate(destination,role,catalog,2,0).contains("revertida"),"transfer save failure rejected")
            unchanged(g,before,path,before_bytes,"failed transfer leaves both teams and files intact")
            g.fail_save=false
            check(g.staff_hire_candidate(destination,role,catalog,2,0).contains(c.name),"transfer free agent")
            check(holder(g,destination,role)==person and dest_state.budget==before_budget-int(c.signing),"same identity and signing")
            check(origin_state==origin_saved and origin_state[Identity.KEY].persons.has(person),"origin record and economy preserved")
            check(dest_state[Identity.KEY].schema==2 and dest_state[Identity.KEY].persons.has(person),"foreign registry reference")
            var view := g.staff_human_market_snapshot()
            var observed := row(view,catalog)
            check(view.status=="ok" and observed.status=="employed" and observed.observed_person_ids==[person] and observed.observed_active_count==1,"deduplicated market")
            check(view.people.size()==1 and view.people[0].employer_team_key==destination and view.people[0].origin_team_key==origin,"employer separate from origin")
            var reloaded := Garage.new(path)
            check(reloaded.staff_human_market_snapshot()==view and holder(reloaded,destination,role)==person,"transfer reload")
            before = g.team_data.duplicate(true)
            before_bytes = bytes(path)
            check(g.staff_hire_candidate(origin,role,catalog,2,0).contains("contrato ativo"),"origin cannot duplicate transferred person")
            unchanged(g,before,path,before_bytes,"origin duplicate no mutation")
            for round_n in range(1,9):
                check(g.staff_settle_round(destination,2,round_n).paid==c.salary,"exact payroll")
                check(g.staff_settle_round(destination,2,round_n).paid==0,"idempotent payroll")
            check(holder(g,destination,role).is_empty() and dest_state[Identity.KEY].persons.has(person),"expiry retains destination history")
            check(row(g.staff_human_market_snapshot(),catalog).status=="unassigned","expiry available")
            check(g.staff_hire_candidate(third,role,catalog,3,0).contains(c.name),"third employer")
            check(holder(g,third,role)==person and row(g.staff_human_market_snapshot(),catalog).observed_person_ids==[person],"same ID across three employers")
            check(Garage.new(path).staff_human_market_snapshot()==g.staff_human_market_snapshot(),"multi-team history reload")
            check(g.staff_release(third,role).contains("rescindido"),"third release")
            check(g.staff_hire_candidate(origin,role,catalog,4,0).contains(c.name) and holder(g,origin,role)==person,"return to origin")
            check(g.staff_human_market_snapshot().people.size()==1,"no extra people")

    var path := "user://exclusivity_051_edges.json"
    var g := FailingGarage.new(path)
    var a := g.get_team("A")
    var b := g.get_team("B")
    var role := "Engenheiro"
    var c := Market.candidate(role,"eng_b")
    # Existing legacy clones are not merged or dismissed by migration.
    Contracts.hire(a,role,c,1,0)
    Contracts.hire(b,role,c,1,0)
    a[Identity.KEY]=Identity.project("A",a).registry
    b[Identity.KEY]=Identity.project("B",b).registry
    g.save()
    var original := g.team_data.duplicate(true)
    var original_bytes := bytes(path)
    check(row(g.staff_human_market_snapshot(),"eng_b").status=="ambiguous_legacy","legacy clone recognized")
    unchanged(g,original,path,original_bytes,"read legacy no writes")
    check(g.staff_hire_candidate("C",role,"eng_b",1,0).contains("ambíguas"),"ambiguous no new clone")
    unchanged(g,original,path,original_bytes,"ambiguous rejection immutable")
    g.staff_release("A",role)
    g.staff_release("B",role)
    check(row(g.staff_human_market_snapshot(),"eng_b").status=="ambiguous_legacy","both archived still ambiguous")
    check(g.staff_hire_candidate("C",role,"eng_b",2,0).contains("ambíguas"),"no silent reconciliation")
    # Save failure rollback in initialized team, including all contract and financial fields.
    original=g.team_data.duplicate(true)
    original_bytes=bytes(path)
    g.fail_save=true
    check(g.staff_hire_candidate("A",role,"eng_a",2,0).contains("revertida"),"save failure explicit")
    unchanged(g,original,path,original_bytes,"save failure rolls back")
    g.fail_save=false
    a.budget=0
    original=g.team_data.duplicate(true)
    original_bytes=bytes(path)
    check(g.staff_hire_candidate("A",role,"eng_a",2,0).contains("insuficiente"),"budget gate")
    unchanged(g,original,path,original_bytes,"budget gate immutable")
    a.budget=12000000
    check(g.staff_hire_candidate("A",role,"eng_a",2,0).contains("Rafael"),"other catalog unaffected by ambiguous clone")
    var corrupt := g.team_data.duplicate(true)
    var duplicate: Dictionary = corrupt["A"]["staff_roster"][role].duplicate(true)
    duplicate[Identity.ORIGIN_FIELD]="A"
    corrupt["B"]["staff_roster"][role]=duplicate
    check(Index.project(corrupt).status=="blocked","two active contracts same ID detected")
    var orphan := {"B":{"staff_roster":{role:duplicate}}}
    check(Index.project(orphan).status=="blocked","orphan foreign origin detected")
    var wrong := {"B":{"staff_roster":{role:duplicate},"staff_identity_registry":{"schema":1,"persons":Identity.project("B",orphan.B).registry.persons}}}
    check(Identity.project("B",wrong.B).status=="blocked","v1 foreign references rejected")
    print("STAFF_EXCLUSIVITY_051_RESULT passed=",passed," failed=",failed," cases=",cases)
    if failed==0 and cases==12 and passed==518:
        print("STAFF_EXCLUSIVITY_051_PASS")
        quit(0)
    else:
        quit(1)
