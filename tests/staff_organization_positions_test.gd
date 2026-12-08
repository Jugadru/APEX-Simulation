extends SceneTree
const Org = preload("res://scripts/core/staff_organization_positions.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Garage = preload("res://scripts/garage.gd")
var passed := 0
var failed := 0
var cases := 0
const EXPECTED := {
    "strategist":"Estrategista", "legacy_team_engineer":"Engenheiro",
    "chief_mechanic":"Chefe de Mecânica", "chief_aerodynamics":"Chefe de Aerodinâmica"
}
const PLANNED := ["team_principal","technical_director","chief_designer","vehicle_dynamics",
    "sporting_director","chief_track_engineer","race_engineer_car_1","race_engineer_car_2",
    "performance_engineer","production_chief","reliability_engineer","logistics",
    "finance_director","commercial_director","scouting","academy"]
func check(ok: bool, label: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        if failed <= 30:
            printerr("STAFF_ORGANIZATION_POSITIONS_FAIL " + label)
func by_key(view: Dictionary) -> Dictionary:
    var result := {}
    for p in view.positions:
        result[p.position_key] = p
    return result
func files(path: String) -> Array:
    var result := []
    for suffix in ["",".bak",".tmp",".pre0651"]:
        result.append(FileAccess.get_file_as_bytes(path+suffix) if FileAccess.file_exists(path+suffix) else null)
    return result
func inspect(team: String, snapshot: Dictionary, stable: Dictionary) -> void:
    var before := snapshot.duplicate(true)
    var view := Org.project(team,snapshot)
    var positions := by_key(view)
    check(view.status=="ok" and view.read_only and view.hierarchy_status=="proposed","valid read")
    check(positions.size()==20 and view.positions.size()==20,"20 unique keys")
    check(view.departments==["direction","technical","competition","operations","management"],"department catalogue")
    var ids := {}
    var people := {}
    for key in positions:
        var p: Dictionary = positions[key]
        var expected_id: String = "apex:position:v1:" + JSON.stringify([team,key]).sha256_text()
        check(p.position_id==expected_id and not ids.has(p.position_id),"stable distinct position")
        ids[p.position_id]=p
        check(stable.get(key)==p.position_id,"independent of occupancy")
        check(p.department in view.departments,"department reference")
        check(p.new_command_grants.is_empty(),"no new authority")
        if EXPECTED.has(key):
            var role: String = EXPECTED[key]
            check(p.legacy_role==role and p.legacy_hiring_supported and p.authority_source=="existing_legacy_system","legacy mapping")
            if snapshot.staff_roster.has(role):
                var c: Dictionary = snapshot.staff_roster[role]
                var pid: String = "apex:legacy:v1:" + JSON.stringify([team,c.id]).sha256_text()
                check(p.status=="occupied" and p.person_id==pid and p.person.person_id==pid,"occupant identity")
                check(p.person.name==c.name and p.contract.salary==c.salary,"profile and contract")
                check(not people.has(pid),"no dual occupancy")
                people[pid]=true
            else:
                check(p.status=="vacant" and p.person_id==null and p.person==null and p.contract==null,"real vacancy")
        else:
            check(key in PLANNED and p.status=="not_supported" and not p.legacy_hiring_supported and p.authority_source=="none","planned position unavailable")
            check(p.person_id==null and p.person==null and p.contract==null,"no fictional hire")
    check(people.size()==snapshot.staff_roster.size(),"all and only existing hires")
    for p in view.positions:
        var next: String = p.proposed_reports_to
        var visited := {p.position_id:true}
        var valid := true
        while not next.is_empty():
            if not ids.has(next) or visited.has(next):
                valid=false
                break
            visited[next]=true
            next=ids[next].proposed_reports_to
        check(valid,"acyclic valid hierarchy")
    check(positions.race_engineer_car_1.scope=="car_1" and positions.race_engineer_car_2.scope=="car_2" and positions.performance_engineer.scope=="both_cars","R1 car scopes")
    check(positions.race_engineer_car_1.profession==positions.race_engineer_car_2.profession,"shared profession separate positions")
    check(positions.legacy_team_engineer.scope=="team" and positions.legacy_team_engineer.proposed_reports_to.is_empty(),"no invented engineer promotion or assignment")
    for key in ["race_engineer_car_1","race_engineer_car_2","performance_engineer"]:
        check(positions[key].proposed_reports_to==positions.technical_director.position_id,"R1 reporting")
    check(view==Org.project(team,snapshot),"deterministic read")
    for p in view.positions:
        p.new_command_grants.append("fake")
        if p.person is Dictionary:
            p.person.name="mutated"
            p.contract.salary=-1
    view.departments.clear()
    check(snapshot==before and Org.project(team,snapshot).departments.size()==5,"detached projection")
    cases+=1

func _initialize() -> void:
    var team := "QA | Atlantic"
    var empty := {"staff_roster":{}}
    var stable := {}
    for p in Org.project(team,empty).positions:
        stable[p.position_key]=p.position_id
    for combo in range(256):
        var code := combo
        var state := {"staff_roster":{}}
        for role in Market.ROLES:
            var choice := code%4
            code=code>>2
            if choice>0:
                state.staff_roster[role]=Market.MARKET[role][choice-1].duplicate(true)
        inspect(team,state,stable)
    check(cases==256,"all roster combinations")
    check(Org.position_id("A|B","C")!=Org.position_id("A","B|C"),"no delimiter collision")
    check(Org.position_id("","strategist").is_empty(),"invalid team ID")
    check(Org.position_id("Other","strategist")!=stable.strategist,"cross-team distinction")
    for bad in [{},{"staff_roster":[]},{"staff_roster":{"Engenheiro":{"id":"x"},"Estrategista":{"id":"x"}}},{"staff_roster":{},"staff_identity_registry":{"schema":99,"persons":{}}}]:
        var before: Dictionary=bad.duplicate(true)
        var blocked := Org.project(team,bad)
        check(blocked.status=="blocked" and bad==before,"blocked invalid source")
        for p in blocked.positions:
            check(p.person_id==null and p.person==null and p.contract==null and p.new_command_grants.is_empty(),"blocked no occupancy/authority")
            check(p.status==("unknown" if p.legacy_hiring_supported else "not_supported"),"blocked not vacancy")
    var path := "user://staff_positions_04_qa.json"
    var g := Garage.new(path)
    var initial := g.team_data.duplicate(true)
    var initial_files := files(path)
    check(g.staff_positions_snapshot("missing").status=="blocked" and g.team_data==initial and files(path)==initial_files,"unknown API no writes")
    var state := g.get_team(team)
    var vacant := by_key(g.staff_positions_snapshot(team))
    check(vacant.legacy_team_engineer.status=="vacant","vacant real garage")
    g.staff_hire_candidate(team,"Engenheiro","eng_b",1,0)
    var saved := g.team_data.duplicate(true)
    var saved_files := files(path)
    var view := g.staff_positions_snapshot(team)
    var current := by_key(view)
    check(current.legacy_team_engineer.status=="occupied","actual hire projected")
    check(current.legacy_team_engineer.position_id==vacant.legacy_team_engineer.position_id,"same position after hire")
    check(current.race_engineer_car_1.status=="not_supported","no automatic assignment")
    check(view==Garage.new(path).staff_positions_snapshot(team),"round trip")
    check(saved==g.team_data and saved_files==files(path),"actual read byte-identical")
    g.staff_release(team,"Engenheiro")
    var released := by_key(g.staff_positions_snapshot(team))
    check(released.legacy_team_engineer.status=="vacant" and released.legacy_team_engineer.position_id==current.legacy_team_engineer.position_id,"release keeps position")
    g.staff_hire_candidate(team,"Engenheiro","eng_a",1,0)
    var replacement := by_key(g.staff_positions_snapshot(team))
    check(replacement.legacy_team_engineer.position_id==current.legacy_team_engineer.position_id and replacement.legacy_team_engineer.person_id!=current.legacy_team_engineer.person_id,"replacement changes person not position")
    check(g.staff_identity_snapshot(team).registry.persons.has(current.legacy_team_engineer.person_id),"departed identity retained")
    print("STAFF_ORGANIZATION_POSITIONS_RESULT passed=",passed," failed=",failed," roster_combinations=",cases)
    if failed==0 and cases==256:
        print("STAFF_ORGANIZATION_POSITIONS_PASS")
        quit(0)
    else:
        quit(1)
