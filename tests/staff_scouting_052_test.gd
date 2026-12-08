extends SceneTree
const Scouting = preload("res://scripts/core/staff_scouting_052.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Garage = preload("res://scripts/garage.gd")
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
var passed := 0
var failed := 0
var cases := 0
const UNKNOWNS := ["performance","potential","personality","ambitions","willingness","career_timeline"]

func check(ok: bool, reason: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("SCOUTING_052_FAIL " + reason)

func report(view: Dictionary, key: String) -> Dictionary:
    for r in view["reports"]:
        if r["report_id"] == key:
            return r
    return {}

func bytes(path: String) -> Array:
    var result := []
    for suffix in ["",".bak",".tmp",".pre0651"]:
        result.append(FileAccess.get_file_as_bytes(path+suffix) if FileAccess.file_exists(path+suffix) else null)
    return result

func fixture(role: String, c: Dictionary) -> Dictionary:
    return {"staff_roster": {role:c.duplicate(true)}}

func _initialize() -> void:
    var blank := Scouting.project({})
    check(blank.status=="ok" and blank.read_only and blank.scope=="observed_garage_teams","empty scope")
    check(blank.reports.size()==12,"catalogue size")
    for role in Market.ROLES:
        for c in Market.MARKET[role]:
            cases+=1
            var key: String = "catalog:" + c.id
            var id: String = "apex:legacy:v1:" + JSON.stringify(["Origin",c.id]).sha256_text()
            var r := report(blank,key)
            check(r.name==c.name and r.specialty==c.specialty and r.profession==role and r.profile_source=="catalog_declaration","declared profile")
            check(r.status=="unobserved" and r.observations.is_empty(),"no fictitious evidence")
            check(r.unknown_fields==UNKNOWNS and not r.has("skill"),"no invented ratings")
            var source := {"Origin":fixture(role,c)}
            var original := source.duplicate(true)
            var active := Scouting.project(source)
            r=report(active,key)
            check(r.status=="employed" and r.observations.size()==1,"active report")
            check(r.observations[0].person_id==id and r.observations[0].origin_team_key=="Origin","actual ID")
            check(r.observations[0].employment=="observed_active" and r.observations[0].employer_team_key=="Origin" and r.observations[0].employment_source=="garage_roster","authoritative employer")
            check(r.observations[0].source=="observed_identity" and r.unknown_fields==UNKNOWNS,"profile provenance, no inferred performance")
            r.observations[0].name="Changed"
            r.unknown_fields.clear()
            check(source==original and report(Scouting.project(source),key).unknown_fields==UNKNOWNS,"detached output")
            var old := {"staff_roster":{},Identity.KEY:Identity.project("Origin",source.Origin).registry}
            var released := Scouting.project({"Origin":old})
            r=report(released,key)
            check(r.status=="unassigned" and r.observations[0].employment=="observed_unassigned" and r.observations[0].employer_team_key==null,"released no fictitious employer")
            var moved: Dictionary = c.duplicate(true)
            moved[Identity.ORIGIN_FIELD]="Origin"
            var transferred := {"Origin":old,"Other":fixture(role,moved)}
            var v := Scouting.project(transferred)
            r=report(v,key)
            check(r.status=="employed" and r.observations.size()==1 and r.observations[0].person_id==id and r.observations[0].employer_team_key=="Other","same ID moved")
            check(v==Scouting.project({"Other":transferred.Other,"Origin":old}),"deterministic order")
            check(v==Scouting.project(JSON.parse_string(JSON.stringify(transferred))),"JSON roundtrip")
            var clone := Scouting.project({"Origin":source.Origin,"Other":fixture(role,c)})
            r=report(clone,key)
            check(r.status=="ambiguous_legacy" and r.observations.size()==2 and r.observations[0].person_id!=r.observations[1].person_id,"distinct legacy observations")
            var blocked := Scouting.project({"Origin":source.Origin,"Bad":{"staff_roster":[]}})
            r=report(blocked,key)
            check(blocked.status=="blocked" and r.status=="unknown" and r.observations[0].employment=="unknown" and r.observations[0].employer_team_key==null and r.observations[0].employment_source=="unverified","blocked withholds employment")
            for item in blocked.reports:
                check(item.status=="unknown","no partial availability")
    var uncatalogued := Scouting.project({"A":{"staff_roster":{"Engenheiro":{"id":"old_unknown","name":"Legacy"}}}})
    var extra := report(uncatalogued,"person:"+Identity.person_id("A","old_unknown"))
    check(uncatalogued.reports.size()==13 and extra.profile_source=="observed_identity" and extra.specialty==null,"observed person outside catalogue")
    check(extra.observations[0].employer_team_key=="A" and extra.unknown_fields==UNKNOWNS,"extra evidence not fabricated")
    var path := "user://scouting_052_qa.json"
    var g := Garage.new(path)
    var before := g.team_data.duplicate(true)
    var disk := bytes(path)
    check(g.staff_scouting_snapshot()==blank and g.team_data==before and bytes(path)==disk,"empty Garage read immutable")
    check(g.staff_hire_candidate("A","Engenheiro","eng_b",1,0).contains("Clara"),"hire existing authority")
    check(g.staff_release("A","Engenheiro").contains("rescindido"),"release existing authority")
    check(g.staff_hire_candidate("B","Engenheiro","eng_b",2,0).contains("Clara"),"transfer existing authority")
    before=g.team_data.duplicate(true)
    disk=bytes(path)
    var actual := g.staff_scouting_snapshot()
    var clara := report(actual,"catalog:eng_b")
    check(clara.observations.size()==1 and clara.observations[0].origin_team_key=="A" and clara.observations[0].employer_team_key=="B","real save transfer")
    check(actual==Garage.new(path).staff_scouting_snapshot(),"reload")
    check(g.team_data==before and bytes(path)==disk,"no save mutation by scouting")
    print("SCOUTING_052_RESULT passed=",passed," failed=",failed," cases=",cases)
    if failed==0 and cases==12 and passed==323:
        print("SCOUTING_052_PASS")
    quit(0 if failed==0 and cases==12 and passed==323 else 1)
