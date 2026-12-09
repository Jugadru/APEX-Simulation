extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Memory=preload("res://scripts/experimental/race_battle_memory_039r1.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("BATTLE_MEMORY_LIVE_039R1_FAIL ",label)
func make_session(data: Dictionary, track: Dictionary, seed: int, climate: String):
	var race=Race.new(data.teams,"Ferrari",seed,{},track,{})
	race.configure_weather(climate)
	var session=Replay.new()
	session.attach(race,{},{},false)
	session.recorded_simulation_revision=Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION
	session.racecraft_audit_enabled=false
	return session
func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var reports: Array=[]
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco"},{"code":"JPN","seed":123,"climate":"Chuva intensa"}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"track missing")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var memory=Memory.new()
		var mirror=Memory.new()
		var epoch: String="lab-"+str(scenario.code)+"-"+str(scenario.seed)
		var samples: int=0
		for i in range(240):
			var ok_a: bool=control.step_tick()
			var ok_b: bool=candidate.step_tick()
			check(ok_a and ok_b,"paired step")
			if not ok_a or not ok_b: break
			if candidate.tick<120 or candidate.tick%5!=0: continue
			var hash_before: String=Codec.sporting_hash(candidate.race,candidate.policy)
			var snapshot: PackedByteArray=var_to_bytes(candidate.race.get_state_snapshot())
			var rng: int=candidate.race.rng.state
			var a: Dictionary=memory.begin(candidate,epoch) if samples==0 else memory.sample(candidate,epoch)
			var b: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok,"live memory sample "+str(a.reason)+" / "+str(b.reason))
			check(var_to_bytes(memory.view())==var_to_bytes(mirror.view()),"independent deterministic reconstruction")
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==hash_before,"observer snapshot RNG and hash unchanged")
			check(not memory.view().motion_authorized and not memory.view().sporting_ready,"no authority")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"paired sporting hash")
		check(samples==25 and memory.view().last_tick==240 and memory.view().drivers.size()==24,"complete fixed sample matrix")
		reports.append({"track":scenario.code,"seed":scenario.seed,"climate":scenario.climate,"samples":samples,"hash":end_hash,"drivers":memory.view().drivers.size()})
	print("BATTLE_MEMORY_LIVE_039R1_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("BATTLE_MEMORY_LIVE_039R1_PASS")
	quit(0 if failures.is_empty() else 1)
