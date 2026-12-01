extends SceneTree
const P=preload("res://scripts/core/race_braking_intelligence_0731.gd")
const L=preload("res://scripts/core/race_longitudinal_069.gd")
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
const O=preload("res://scripts/core/race_overtaking_intelligence_066912.gd")
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);printerr("0731_FAIL ",label)
# Real RaceSpace path, controlled schematic geometry, not track telemetry.
func tactical_car(id: int, progress: float, lane: float) -> Dictionary:
	return {"id":id,"progress":progress,"race_lane":lane,"pit_left":0.0,"finished":false,
		"skill":100.0,"risk_tolerance":100.0,"spatial_awareness":100.0,
		"defense_aggression":0.0,"attack_charge":2.0,"combat_state":"closing",
		"combat_target_id":-1,"combat_attempts":0,"combat_pass_pending":false,
		"combat_hesitation_s":0.0,"wear":0.0,"tire":"Médio","combat_cooldown":0.0,
		"race_defending_against":-1,"race_defense_line":lane}

func tactical_plan(grid: Array, metrics: Dictionary, track: Dictionary, dry: Dictionary, enabled: bool) -> Dictionary:
	return Space.plan(grid,metrics,0.2,track,{"length":1000.0},dry,false,false,true,false,
		30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,enabled)

func tactical_fixture(dry: Dictionary) -> void:
	var attacker: Dictionary=tactical_car(1,0.35,0.0)
	var defender: Dictionary=tactical_car(2,0.37,-0.5)
	attacker.combat_target_id=2
	attacker[L.KEY]=100.0
	attacker[O.PREPARATION_KEY]={"target":2,"stable_s":3.0,"relative_pace_s":1.0}
	var grid: Array=[attacker,defender]
	var track: Dictionary={"code":"TEST","lap_km":1.0,"race_width_m":14.0,"overtake_zones":[[0.0,1.0]]}
	var curve: Dictionary={"legacy_factor":1.0,"load":0.0,"ahead_load":0.5,"mean":0.0,"progress":0.35,"corners":[{"apex":0.37,"severity":1.0}]}
	curve[P.KEY]=true
	var metrics: Dictionary={1:{"target":10.0,"decision_pace":10.0,"line_load":0.0},2:{"target":11.0,"decision_pace":11.0,"line_load":0.0}}
	metrics[1][L.KEY]=curve
	var frozen: PackedByteArray=var_to_bytes([grid,metrics,track,dry])
	var baseline: Dictionary=tactical_plan(grid,metrics,track,dry,false)
	var unsafe: Dictionary=tactical_plan(grid,metrics,track,dry,true)
	check(str(baseline[1].event)=="attack","046 control commits fresh attack")
	check(bool(unsafe[1].states[P.KEY].attack_veto),"047 real RaceSpace braking veto")
	check(str(unsafe[1].event)!="attack" and int(unsafe[1].states.combat_attempts)==0,"veto prevents fresh sporting commitment")
	check(var_to_bytes([grid,metrics,track,dry])==frozen,"veto does not mutate frozen inputs")
	curve.corners=[{"apex":0.75,"severity":1.0}]
	var safe: Dictionary=tactical_plan(grid,metrics,track,dry,true)
	check(not bool(safe[1].states[P.KEY].attack_veto) and str(safe[1].event)=="attack","safe fresh attack still permitted")
	print("0731_TACTICAL_VETO_REPORT ",JSON.stringify({"baseline_event":baseline[1].event,"unsafe_event":unsafe[1].event,"unsafe_veto":unsafe[1].states[P.KEY].attack_veto,"safe_event":safe[1].event}))

func run() -> void:
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var wet: Dictionary={"grip_factor":0.7,"wetness_factor":0.8}
	tactical_fixture(dry)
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
		session.attach(race,{}, {},i!=1)
		check(session.recorded_simulation_revision==Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION,"new session actually defaults to 047")
		if i==2: session.recorded_simulation_revision=Replay.OVERTAKING_PREPARATION_SIMULATION_REVISION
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
	var historical=Replay.new()
	var historical_data: Dictionary=sessions[2].export_data()
	check(str(historical_data.simulation_revision)==Replay.OVERTAKING_PREPARATION_SIMULATION_REVISION,"historical archive stamped 046")
	var historical_loaded: bool=historical.load_data(historical_data)
	check(historical_loaded,"046 historical archive import after promotion")
	if historical_loaded:
		check(historical.seek(330) and historical.seek(150) and historical.seek(330) and historical.first_divergence<0,"046 historical replay seek after promotion")
		check(Codec.sporting_hash(historical.race,historical.policy)==Codec.sporting_hash(sessions[2].race,sessions[2].policy),"046 historical hash retained")
	var fork=Replay.new()
	check(fork.load_live_session(sessions[0]) and fork.recorded_simulation_revision==Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION and fork.seek(330) and fork.first_divergence<0,"047 live fork revision and seek")
	print("0731_SMOKE_REPORT ",JSON.stringify({"observations":observed,"reserve_active":reserved,"effective_motion":effective,"hash":expected}))
	if failures.is_empty(): print("BRAKING_INTELLIGENCE_0731_PASS")
	quit(0 if failures.is_empty() else 1)
