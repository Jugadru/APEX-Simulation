extends SceneTree
const Index = preload("res://scripts/core/staff_human_market_index.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
const Garage = preload("res://scripts/garage.gd")
const Contracts = preload("res://scripts/core/staff_contracts.gd")
var passed := 0
var failed := 0

func check(ok: bool, label: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("STAFF_HUMAN_MARKET_05_FAIL " + label)

func candidate(view: Dictionary, id: String) -> Dictionary:
    for c in view["candidates"]:
        if c["catalog_id"] == id:
            return c
    return {}

func fixture(role: String, id: String) -> Dictionary:
    return {"staff_roster": {role: Market.candidate(role,id)}}

func archived(team: String, role: String, id: String) -> Dictionary:
    var initial := fixture(role,id)
    var view := Identity.project(team,initial)
    return {"staff_roster": {}, Identity.KEY: view["registry"]}

func file_bytes(path: String) -> Array:
    var result := []
    for suffix in ["",".bak",".tmp",".pre0651"]:
        result.append(FileAccess.get_file_as_bytes(path+suffix) if FileAccess.file_exists(path+suffix) else null)
    return result

func _initialize() -> void:
    var blank := Index.project({})
    check(blank.status=="ok" and blank.read_only and blank.global_hiring_enabled,"empty scope read-only")
    check(blank.candidates.size()==12 and blank.people.is_empty(),"12 catalogue entries no fictitious people")
    for role in Market.ROLES:
        for spec in Market.MARKET[role]:
            var id: String = spec["id"]
            var expected_a: String = "apex:legacy:v1:" + JSON.stringify(["A",id]).sha256_text()
            var expected_b: String = "apex:legacy:v1:" + JSON.stringify(["B",id]).sha256_text()
            check(candidate(blank,id).status=="unobserved","never observed "+id)
            var one := {"A":fixture(role,id)}
            var snapshot := one.duplicate(true)
            var occupied := Index.project(one)
            var row := candidate(occupied,id)
            check(row.status=="employed" and row.observed_active_count==1 and row.observed_person_ids==[expected_a],"one active "+id)
            check(occupied.people.size()==1 and occupied.people[0].person_id==expected_a and occupied.people[0].employer_team_key=="A" and occupied.people[0].legacy_role==role,"actual employer "+id)
            check(not row.has("skill") and not occupied.people[0].has("skill"),"no rating exposure")
            occupied.people[0].name="modified"
            row.observed_person_ids.clear()
            check(one==snapshot and candidate(Index.project(one),id).observed_person_ids==[expected_a],"detached data "+id)
            var retired := {"A":archived("A",role,id)}
            var inactive := Index.project(retired)
            check(candidate(inactive,id).status=="unassigned" and candidate(inactive,id).observed_active_count==0,"released identity "+id)
            check(inactive.people[0].employer_team_key==null and inactive.people[0].legacy_role==null,"no invented employer "+id)
            var clones := {"B":fixture(role,id),"A":fixture(role,id)}
            var conflict := Index.project(clones)
            var pair := [expected_a,expected_b]
            pair.sort()
            check(candidate(conflict,id).status=="ambiguous_legacy" and candidate(conflict,id).observed_active_count==2 and candidate(conflict,id).observed_person_ids==pair,"preserve duplicate origins "+id)
            check(conflict.people.size()==2 and conflict.people[0].person_id==expected_a and conflict.people[1].person_id==expected_b,"distinct origins "+id)
            check(conflict==Index.project({"A":clones.A,"B":clones.B}),"stable order "+id)
            check(conflict==Index.project(JSON.parse_string(JSON.stringify(clones))),"JSON roundtrip "+id)
            var mixed := Index.project({"A":retired.A,"B":clones.B})
            check(candidate(mixed,id).status=="ambiguous_legacy" and candidate(mixed,id).observed_active_count==1,"active and archived ambiguity "+id)
            var both_archived := Index.project({"A":retired.A,"B":archived("B",role,id)})
            check(candidate(both_archived,id).status=="ambiguous_legacy" and candidate(both_archived,id).observed_active_count==0,"two archived identities not collapsed "+id)
    var unknown := Index.project({"A":{"staff_roster":{"Engenheiro":{"id":"unknown_id","name":"Legacy"}}}})
    check(unknown.status=="ok" and unknown.people.size()==1 and unknown.people[0].legacy_catalog_id=="unknown_id" and unknown.candidates.size()==12,"uncatalogued observation preserved")
    for malformed in [{"B":[]},{"B":{}},{"B":{"staff_roster":[]}},{"B":{"staff_roster":{},"staff_identity_registry":{"schema":99,"persons":{}}}},{"B":{"staff_roster":{"Engenheiro":{"id":"est_a"}}}},{42:{"staff_roster":{}}}]:
        var data: Dictionary = malformed.duplicate(true)
        data["A"]=fixture("Engenheiro","eng_b")
        var original := data.duplicate(true)
        var blocked := Index.project(data)
        check(blocked.status=="blocked" and not blocked.diagnostics.is_empty() and data==original,"incomplete data blocks global status")
        for c in blocked.candidates:
            check(c.status=="unknown","no availability claims for incomplete scope")
    var path := "user://staff_human_market_05_qa.json"
    var game := Garage.new(path)
    var before := game.team_data.duplicate(true)
    var bytes := file_bytes(path)
    check(game.staff_human_market_snapshot().people.is_empty() and game.team_data==before and file_bytes(path)==bytes,"Garage blank read no writes")
    game.staff_hire_candidate("A","Engenheiro","eng_b",1,0)
    # Reconstruct pre-0.5.1 clone using the historical contract mechanism,
    # not the now-exclusive public Garage hiring route.
    var legacy := game.get_team("B")
    Contracts.hire(legacy,"Engenheiro",Market.candidate("Engenheiro","eng_b"),1,0)
    legacy[Identity.KEY] = Identity.project("B",legacy)["registry"]
    game.save()
    var two := game.staff_human_market_snapshot()
    check(candidate(two,"eng_b").status=="ambiguous_legacy" and candidate(two,"eng_b").observed_active_count==2,"legacy clone preserved from pre-exclusivity save")
    game.staff_release("A","Engenheiro")
    var after := game.staff_human_market_snapshot()
    check(candidate(after,"eng_b").status=="ambiguous_legacy" and candidate(after,"eng_b").observed_active_count==1,"release observed")
    before=game.team_data.duplicate(true)
    bytes=file_bytes(path)
    check(after==Garage.new(path).staff_human_market_snapshot(),"save reload")
    check(game.team_data==before and file_bytes(path)==bytes,"global read no writes")
    print("STAFF_HUMAN_MARKET_05_RESULT passed=",passed," failed=",failed)
    if failed==0 and passed==242:
        print("STAFF_HUMAN_MARKET_05_PASS")
        quit(0)
    else:
        quit(1)
