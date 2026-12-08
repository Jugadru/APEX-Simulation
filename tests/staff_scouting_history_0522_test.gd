extends SceneTree
const Garage = preload("res://scripts/garage.gd")
const History = preload("res://scripts/core/staff_scouting_history_0522.gd")
const Watch = preload("res://scripts/core/staff_watchlist_0521.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Identity = preload("res://scripts/core/staff_professional_identity.gd")
const Contracts = preload("res://scripts/core/staff_contracts.gd")
const Championship = preload("res://scripts/championship_2012.gd")
const Flow = preload("res://scripts/apex_championship_flow.gd")

class FailingGarage extends Garage:
    var fail_save := false
    func save() -> bool:
        return false if fail_save else super.save()

# Real championship persistence and flow callbacks, with a classified grid fixture.
class RaceFixture extends RefCounted:
    var finished := true
    var track: Dictionary = {}
    var clock := 6000.0
    var order: Array = []
    func get_sorted() -> Array:
        return order

class HostFixture extends RefCounted:
    var championship
    var garage
    var race
    var replay_session = null
    var commentary = null
    var championship_race_active := true
    var championship_result_saved := false
    var run_button := Button.new()
    func _reconcile_championship_rewards() -> void:
        Flow._reconcile_championship_rewards(self)

var passed := 0
var failed := 0
var cases := 0

func check(ok: bool, reason: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("SCOUTING_HISTORY_0522_FAIL " + reason)

func bytes(path: String) -> Array:
    var result := []
    for suffix in ["",".bak",".tmp",".pre0651"]:
        result.append(FileAccess.get_file_as_bytes(path+suffix) if FileAccess.file_exists(path+suffix) else null)
    return result

func records(g, team: String, target: String) -> Array:
    return g.staff_scouting_history_snapshot(team).by_target.get(target, [])

func _initialize() -> void:
    for role in Market.ROLES:
        for c in Market.MARKET[role]:
            cases += 1
            var path := "user://scouting_history_0522_%d.json" % cases
            var g := FailingGarage.new(path)
            var observer := g.get_team("Observer")
            g.get_team("Origin")
            g.get_team("Other")
            var catalog: String = "catalog:" + c.id
            var person: String = "person:" + Identity.person_id("Origin",c.id)
            var before := g.team_data.duplicate(true)
            var disk := bytes(path)
            check(g.staff_scouting_history_snapshot("Observer").by_target.is_empty() and not observer.has(History.KEY),"old save has no fabricated observations")
            check(g.staff_observe_completed_gp("Observer",1,1).ok and not observer.has(History.KEY),"empty watchlist no write")
            check(not g.staff_observe_completed_gp("missing",1,1).ok and not g.team_data.has("missing"),"no new team")
            check(g.team_data==before and bytes(path)==disk,"read and empty GP immutable")
            check(g.staff_watchlist_set("Observer",catalog,true).changed,"follow catalogue")
            before=g.team_data.duplicate(true)
            disk=bytes(path)
            g.fail_save=true
            check(not g.staff_observe_completed_gp("Observer",1,2).ok and not observer.has(History.KEY),"first write rollback")
            check(g.team_data==before and bytes(path)==disk,"failed snapshot immutable")
            g.fail_save=false
            check(g.staff_observe_completed_gp("Observer",1,2).changed,"new GP observation")
            var first := records(g,"Observer",catalog)
            check(first.size()==1 and first[0].round==2 and first[0].status=="unobserved" and first[0].observations.is_empty(),"no fabricated identity or GP1")
            check(g.staff_scouting_history_snapshot("Origin").by_target.is_empty(),"per-team isolation")
            check(observer.budget==before.Observer.budget and g.team_data.Origin==before.Origin,"no costs or employer writes")
            check(g.staff_hire_candidate("Origin",role,c.id,1,2).contains(c.name),"real hire")
            check(g.staff_watchlist_set("Observer",person,true).changed,"follow person")
            before=g.team_data.duplicate(true)
            disk=bytes(path)
            check(not g.staff_observe_completed_gp("Observer",1,2).changed and not g.staff_observe_completed_gp("Observer",1,1).changed,"duplicate and older GP ignored")
            check(records(g,"Observer",person).is_empty() and g.team_data==before and bytes(path)==disk,"no backfill after new follow")
            check(g.staff_observe_completed_gp("Observer",1,3).changed,"observe actual employer")
            var active := records(g,"Observer",person)
            check(active.size()==1 and active[0].observations[0].employer_team_key=="Origin" and active[0].observations[0].person_id==person.trim_prefix("person:"),"person evidence")
            check(records(g,"Observer",catalog).size()==2,"catalogue separate")
            check(g.staff_release("Origin",role).contains("rescindido"),"release")
            check(g.staff_observe_completed_gp("Observer",1,4).changed and records(g,"Observer",person)[1].status=="unassigned","observed departure")
            check(g.staff_hire_candidate("Other",role,c.id,2,0).contains(c.name),"transfer")
            check(g.staff_observe_completed_gp("Observer",2,1).changed,"next season")
            var moved := records(g,"Observer",person)
            check(moved.size()==3 and moved[2].season_serial==2 and moved[2].observations[0].employer_team_key=="Other","same identity, new employer")
            check(moved[0].observations[0].employer_team_key=="Origin","history not overwritten")
            check(Garage.new(path).staff_scouting_history_snapshot("Observer")==g.staff_scouting_history_snapshot("Observer"),"reload normalizes stamp")
            moved[0].observations.clear()
            check(records(g,"Observer",person)[0].observations.size()==1,"detached history")
            before=g.team_data.duplicate(true)
            disk=bytes(path)
            g.fail_save=true
            check(not g.staff_observe_completed_gp("Observer",2,2).ok,"subsequent save failure")
            check(g.team_data==before and bytes(path)==disk,"rollback history append")
            g.fail_save=false
            check(g.staff_watchlist_set("Observer",person,false).changed,"unfollow")
            check(g.staff_observe_completed_gp("Observer",2,3).changed,"still follows catalogue")
            check(records(g,"Observer",person).size()==3,"retained history, no observation while unfollowed")
            check(g.staff_watchlist_set("Observer",person,true).changed,"refollow")
            check(g.staff_observe_completed_gp("Observer",2,4).changed and records(g,"Observer",person).size()==4,"resume without filling gap")
    var path := "user://scouting_history_0522_edges.json"
    var g := FailingGarage.new(path)
    var a := g.get_team("A")
    var b := g.get_team("B")
    var c := Market.candidate("Engenheiro","eng_b")
    Contracts.hire(a,"Engenheiro",c,1,0)
    Contracts.hire(b,"Engenheiro",c,1,0)
    check(g.staff_watchlist_set("A","catalog:eng_b",true).changed,"follow ambiguous catalogue")
    check(g.staff_observe_completed_gp("A",1,1).changed,"capture distinct legacy observations")
    var row: Dictionary = records(g,"A","catalog:eng_b")[0]
    check(row.status=="ambiguous_legacy" and row.observations.size()==2 and row.observations[0].person_id!=row.observations[1].person_id,"no clone fusion")
    g.team_data["Bad"]={"staff_roster":[]}
    check(g.staff_observe_completed_gp("A",1,2).changed,"record unknown on incomplete market")
    row=records(g,"A","catalog:eng_b")[1]
    check(row.status=="unknown" and row.observations.is_empty(),"no partial employment assertion")
    g.team_data.erase("Bad")
    var preserved: Dictionary = a[History.KEY].duplicate(true)
    for invalid in [{"schema":99,"frames":[]},{"schema":1,"frames":[{"season_serial":1,"round":1,"reports":[]}]},{"schema":1,"frames":[preserved.frames[0],preserved.frames[0]]},null]:
        a[History.KEY]=invalid
        var original := g.team_data.duplicate(true)
        var disk := bytes(path)
        check(g.staff_scouting_history_snapshot("A").status=="blocked","invalid history blocked")
        check(not g.staff_observe_completed_gp("A",1,3).ok,"invalid history not overwritten")
        check(g.team_data==original and bytes(path)==disk,"opaque history preserved")
    a[History.KEY]=preserved
    check(not g.staff_observe_completed_gp("A",0,1).ok and not g.staff_observe_completed_gp("A",1,0).ok,"invalid stamp")
    _flow_test()
    print("SCOUTING_HISTORY_0522_RESULT passed=",passed," failed=",failed," cases=",cases)
    if failed==0 and cases==12:
        print("SCOUTING_HISTORY_0522_PASS")
    quit(0 if failed==0 and cases==12 else 1)

func _flow_test() -> void:
    var host := HostFixture.new()
    host.garage=Garage.new("user://scouting_history_flow_garage.json")
    host.championship=Championship.new("user://scouting_history_flow_season.json")
    host.race=RaceFixture.new()
    var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
    var team := "Ferrari"
    check(host.championship.start_new(team,42,fixture.tracks,fixture.teams),"real championship start")
    host.garage.get_team(team)
    for t in fixture.teams:
        for driver in t.drivers:
            host.race.order.append({"name":driver.name,"team":t.name,"best_lap":90.0})
    # First saved GP predates following; reconciliation must not fabricate it.
    check(host.championship.record_result(fixture.tracks[0],host.race.order,6000.0).ok,"old saved result")
    check(host.garage.staff_watchlist_set(team,"catalog:eng_b",true).changed,"follow after old GP")
    host._reconcile_championship_rewards()
    check(records(host.garage,team,"catalog:eng_b").is_empty(),"no retroactive observation")
    host.race.track=fixture.tracks[1]
    host.replay_session={"playback":true}
    Flow._commit_championship_result(host)
    check(host.championship.state.round_index==1 and records(host.garage,team,"catalog:eng_b").is_empty(),"playback cannot collect evidence")
    host.replay_session=null
    host.race.finished=false
    Flow._commit_championship_result(host)
    check(records(host.garage,team,"catalog:eng_b").is_empty(),"unfinished GP cannot collect evidence")
    host.race.finished=true
    Flow._commit_championship_result(host)
    var captured := records(host.garage,team,"catalog:eng_b")
    check(host.championship_result_saved and captured.size()==1 and captured[0].round==2,"real commit observes only GP2")
    Flow._commit_championship_result(host)
    host._reconcile_championship_rewards()
    check(records(host.garage,team,"catalog:eng_b")==captured,"repeat and reconciliation immutable")
    check(records(Garage.new(host.garage.save_path),team,"catalog:eng_b")==captured,"flow observation persists")
    host.run_button.free()
