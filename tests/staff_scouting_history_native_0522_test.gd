extends SceneTree
## Focused native championship end-to-end fixture; one lap, 24 cars, real classification.
## Not an endurance/normal-distance GP test.
var passed := 0
var failed := 0
func check(ok: bool, reason: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("SCOUTING_NATIVE_0522_FAIL " + reason)

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var host = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(host)
    await process_frame
    host.set_process(false)
    var tracks: Array = host.season_tracks.duplicate(true)
    tracks[0]["laps"] = 1
    host.season_tracks = tracks
    host._new_championship()
    var team: String = host.selected_team
    check(host.championship_mode and host.championship.has_season(),"native career starts")
    host._hire_staff_candidate("Engenheiro","eng_c")
    var target := "catalog:eng_c"
    check(host.garage.staff_watchlist_set(team,target,true).changed,"explicit follow")
    check(host.garage.staff_scouting_history_snapshot(team).by_target.is_empty(),"no pre-race observation")
    host._start_race()
    check(host.race != null and host.race.lap_count==1 and host.race.cars.size()==24 and host.championship_race_active,"real one-lap 24-car session")
    host.race.running = true
    var ticks := 0
    while not host.race.finished and ticks < 12000:
        host.race.step(0.20)
        ticks += 1
    check(host.race.finished and host.race.finish_results_validated,"native finished classification")
    if host.race.finished:
        var before: Dictionary = host.garage.staff_scouting_history_snapshot(team)
        check(before.by_target.is_empty(),"no observation before result save")
        host._commit_championship_result()
        var history: Dictionary = host.garage.staff_scouting_history_snapshot(team)
        var records: Array = history.by_target.get(target,[])
        check(host.championship_result_saved and host.championship.state.round_index==1 and host.championship.state.results[0].positions.size()==24,"actual championship classification persisted")
        check(records.size()==1 and records[0].round==1 and records[0].season_serial==int(host.championship.state.serial),"one GP evidence")
        if records.size()==1:
            check(records[0].status=="employed" and records[0].observations.size()==1 and records[0].observations[0].employer_team_key==team,"actual employer after settlement")
        host._commit_championship_result()
        host._reconcile_championship_rewards()
        check(host.garage.staff_scouting_history_snapshot(team)==history,"idempotent native callbacks")
        var restored=load("res://scripts/garage.gd").new(host.garage.save_path)
        check(restored.staff_scouting_history_snapshot(team)==history,"native observation reload")
    print("SCOUTING_NATIVE_0522_RESULT passed=",passed," failed=",failed," ticks=",ticks," laps=1 cars=24")
    if failed==0 and passed==11:
        print("SCOUTING_NATIVE_0522_PASS")
    quit(0 if failed==0 and passed==11 else 1)
