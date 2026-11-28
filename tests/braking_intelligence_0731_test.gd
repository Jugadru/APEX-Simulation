extends SceneTree
const P=preload("res://scripts/core/race_braking_intelligence_0731.gd")
const L=preload("res://scripts/core/race_longitudinal_069.gd")
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);printerr("0731_FAIL ",label)
func run() -> void:
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var wet: Dictionary={"grip_factor":0.7,"wetness_factor":0.8}
	var expert: Dictionary={"skill":100.0,"risk_tolerance":100.0,"tire":"Médio","wear":0.0,L.KEY:100.0}
	var cautious: Dictionary=expert.duplicate()
	cautious.skill=45.0;cautious.risk_tolerance=20.0
	check(P.utilization(expert,dry)>P.utilization(cautious,dry),"skill and risk change planning point")
	check(P.utilization(expert,wet)<P.utilization(expert,dry),"rain reserve")
	var worn: Dictionary=expert.duplicate();worn.wear=90.0
	check(P.utilization(worn,dry)<P.utilization(expert,dry),"wear reserve")
	var curve: Dictionary={"legacy_factor":1.0,"load":0.0,"ahead_load":0.0,"mean":0.0,"progress":0.90,"corners":[{"apex":0.02,"severity":1.0}]}
	curve.ahead_load=0.5
	var before: Dictionary=L.motion_envelope(expert,curve,10.0,1000.0,dry)
	var fast: Dictionary=P.plan(expert,curve,10.0,1000.0,dry)
	var slow: Dictionary=P.plan(cautious,curve,10.0,1000.0,dry)
	check(float(fast.target)<float(before.target) and float(slow.target)<float(fast.target),"no artificial speed or grip")
	check(fast.limits==before.limits,"physical braking force unchanged")
	curve.progress=0.94
	check(not P.attack_allows(expert,curve,10.0,1000.0,wet),"unsafe fresh attack veto across finish")
	curve.progress=0.50
	check(P.attack_allows(expert,curve,10.0,1000.0,dry),"distant corner no veto")
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var track: Dictionary=season.tracks[0]
	var sessions: Array=[]
	for i in range(3):
		var race=Race.new(season.teams,"Ferrari",731,{},track,{})
		var session=Replay.new()
		session.attach(race,{}, {},i==0)
		if i<2: session.recorded_simulation_revision=Replay.BRAKING_INTELLIGENCE_EXPERIMENTAL_SIMULATION_REVISION
		sessions.append(session)
	var observed: int=0
	var reserved: int=0
	var effective: int=0
	for tick in range(330):
		for session in sessions:
			if not session.step_tick(): check(false,"tick rejected")
		for car in sessions[0].race.cars:
			var state: Dictionary=car.get(P.KEY,{})
			if not state.is_empty():
				observed+=1
				if bool(state.reserve_active): reserved+=1
				if float(state.proposal_distance_reduction_m)>0.000001: effective+=1
				check(float(state.target_mps)<=float(state.baseline_target_mps)+0.000001,"hard cap respected")
	check(observed>0 and reserved>0 and effective>0,"actual reserve and motion active")
	var expected: String=Codec.sporting_hash(sessions[0].race,sessions[0].policy)
	check(expected==Codec.sporting_hash(sessions[1].race,sessions[1].policy),"deterministic recorded/live")
	for car in sessions[2].race.cars: check(not car.has(P.KEY),"046 historical state untouched")
	var archive=Replay.new()
	var loaded: bool=archive.load_data(sessions[0].export_data())
	check(loaded,"047 archive load")
	if loaded:
		check(archive.seek(330) and archive.seek(150) and archive.seek(330) and archive.first_divergence<0,"047 archive seek")
		check(Codec.sporting_hash(archive.race,archive.policy)==expected,"047 archive hash")
	print("0731_SMOKE_REPORT ",JSON.stringify({"observations":observed,"reserve_active":reserved,"effective_motion":effective,"hash":expected}))
	if failures.is_empty(): print("BRAKING_INTELLIGENCE_0731_PASS")
	quit(0 if failures.is_empty() else 1)
