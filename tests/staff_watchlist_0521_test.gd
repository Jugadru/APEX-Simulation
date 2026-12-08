extends SceneTree
const Garage = preload("res://scripts/garage.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
const Watch = preload("res://scripts/core/staff_watchlist_0521.gd")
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
        printerr("WATCHLIST_0521_FAIL " + reason)

func bytes(path: String) -> Array:
    var result := []
    for suffix in ["",".bak",".tmp",".pre0651"]:
        result.append(FileAccess.get_file_as_bytes(path+suffix) if FileAccess.file_exists(path+suffix) else null)
    return result

func entry(g, team: String, target: String) -> Dictionary:
    for row in g.staff_watchlist_snapshot(team).entries:
        if row.report_id==target:
            return row
    return {}

func _initialize() -> void:
    for role in Market.ROLES:
        for c in Market.MARKET[role]:
            cases+=1
            var path := "user://watchlist_0521_%d.json" % cases
            var g := FailingGarage.new(path)
            var observer := g.get_team("Observer")
            var origin := g.get_team("Origin")
            var dest := g.get_team("Destination")
            var catalog: String = "catalog:" + c.id
            var person: String = "person:apex:legacy:v1:" + JSON.stringify(["Origin",c.id]).sha256_text()
            var before := g.team_data.duplicate(true)
            var disk := bytes(path)
            check(g.staff_watchlist_snapshot("Observer").targets.is_empty() and not observer.has(Watch.KEY),"old save no implicit migration")
            check(g.staff_watchlist_snapshot("missing").status=="blocked" and not g.staff_watchlist_set("missing",catalog,true).ok,"no team creation")
            check(not g.staff_watchlist_set("Observer",person,true).ok,"unobserved person not fabricated")
            check(g.team_data==before and bytes(path)==disk,"reads and rejection immutable")
            g.fail_save=true
            check(not g.staff_watchlist_set("Observer",catalog,true).ok and not observer.has(Watch.KEY),"first write rollback")
            check(g.team_data==before and bytes(path)==disk,"failed initial save immutable")
            g.fail_save=false
            check(g.staff_watchlist_set("Observer",catalog,true).changed,"follow catalogue")
            check(entry(g,"Observer",catalog).target_kind=="catalog" and entry(g,"Observer",catalog).status=="unobserved","unobserved catalogue explicit")
            check(g.staff_watchlist_snapshot("Origin").targets.is_empty(),"team isolated")
            check(observer.budget==before.Observer.budget and origin==before.Origin and dest==before.Destination,"no cost or other team change")
            before=g.team_data.duplicate(true)
            disk=bytes(path)
            check(g.staff_watchlist_set("Observer",catalog,true).ok and not g.staff_watchlist_set("Observer",catalog,true).changed,"idempotent add")
            check(g.team_data==before and bytes(path)==disk,"duplicate no write")
            check(g.staff_hire_candidate("Origin",role,c.id,1,0).contains(c.name),"hire existing route")
            check(g.staff_watchlist_snapshot("Observer").targets==[catalog],"no silent conversion to person")
            check(g.staff_watchlist_set("Observer",person,true).changed,"follow exact identity")
            check(entry(g,"Observer",person).observations[0].employer_team_key=="Origin","first employer")
            check(g.staff_release("Origin",role).contains("rescindido"),"release")
            check(entry(g,"Observer",person).status=="unassigned","observe departure")
            check(g.staff_hire_candidate("Destination",role,c.id,2,0).contains(c.name),"transfer")
            check(entry(g,"Observer",person).observations[0].employer_team_key=="Destination" and entry(g,"Observer",person).report_id==person,"same target new employer")
            check(g.staff_watchlist_snapshot("Observer").targets==[catalog,person],"separate stable targets")
            check(Garage.new(path).staff_watchlist_snapshot("Observer")==g.staff_watchlist_snapshot("Observer"),"reload watchlist and transfer")
            var snapshot := g.staff_watchlist_snapshot("Observer")
            snapshot.targets.clear()
            snapshot.entries[0].observations.clear()
            check(g.staff_watchlist_snapshot("Observer").targets.size()==2,"detached view")
            before=g.team_data.duplicate(true)
            disk=bytes(path)
            g.fail_save=true
            check(not g.staff_watchlist_set("Observer",person,false).ok,"removal save failure")
            check(g.team_data==before and bytes(path)==disk,"failed removal immutable")
            g.fail_save=false
            check(g.staff_watchlist_set("Observer",person,false).changed,"remove exact person")
            check(g.staff_watchlist_snapshot("Observer").targets==[catalog],"catalogue unaffected")
            check(Garage.new(path).staff_watchlist_snapshot("Observer").targets==[catalog],"removal persists")
    var path := "user://watchlist_0521_edges.json"
    var g := FailingGarage.new(path)
    var a := g.get_team("A")
    var b := g.get_team("B")
    var c := Market.candidate("Engenheiro","eng_b")
    Contracts.hire(a,"Engenheiro",c,1,0)
    Contracts.hire(b,"Engenheiro",c,1,0)
    var id_a := "person:"+Identity.person_id("A","eng_b")
    var id_b := "person:"+Identity.person_id("B","eng_b")
    check(g.staff_watchlist_set("A",id_a,true).changed and g.staff_watchlist_set("A",id_b,true).changed,"distinct clone targets")
    check(entry(g,"A",id_a).observations[0].employer_team_key=="A" and entry(g,"A",id_b).observations[0].employer_team_key=="B","clone observations never merged")
    check(not g.staff_watchlist_set("A","catalog:not_present",true).ok,"unknown catalog rejected")
    g.team_data["Bad"]={"staff_roster":[]}
    check(entry(g,"A",id_a).status=="unknown" and entry(g,"A",id_a).observations[0].employer_team_key==null,"blocked market withholds employer")
    check(not g.staff_watchlist_set("A","catalog:eng_a",true).ok,"blocked add")
    check(g.staff_watchlist_set("A",id_a,false).changed,"blocked market allows removal")
    g.team_data.erase("Bad")
    g.team_data.erase("B")
    check(not entry(g,"A",id_b).resolved and entry(g,"A",id_b).status=="unknown","missing target retained")
    check(g.staff_watchlist_set("A",id_b,false).changed,"remove missing target")
    for invalid in [{"schema":99,"targets":[]},{"schema":1,"targets":["catalog:x","catalog:x"]},{"schema":1,"targets":["person:bad"]},null]:
        a[Watch.KEY]=invalid
        var before := g.team_data.duplicate(true)
        var disk := bytes(path)
        check(g.staff_watchlist_snapshot("A").status=="blocked","invalid ledger blocked")
        check(not g.staff_watchlist_set("A","catalog:eng_a",true).ok and not g.staff_watchlist_set("A","catalog:eng_a",false).ok,"no overwrite invalid ledger")
        check(g.team_data==before and bytes(path)==disk,"opaque ledger preserved")
    print("WATCHLIST_0521_RESULT passed=",passed," failed=",failed," cases=",cases)
    if failed==0 and cases==12:
        print("WATCHLIST_0521_PASS")
    quit(0 if failed==0 and cases==12 else 1)
