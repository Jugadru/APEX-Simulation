extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Multi=preload("res://scripts/experimental/race_multi_rival_039r2.gd")
const Memory=preload("res://scripts/experimental/race_battle_memory_039r1.gd")
const Legacy=preload("res://scripts/experimental/race_driver_judgement_033.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("MULTI_RIVAL_LIVE_039R2_FAIL ",label)
func make_session(data: Dictionary,track: Dictionary,seed: int,climate: String):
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
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var old=Memory.new()
		var multi=Multi.new()
		var mirror=Multi.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var base_ready: int=0
		var multi_ready: int=0
		var screened_ready: int=0
		var pair_samples: int=0
		var elapsed: int=0
		var baseline_elapsed: int=0
		var baseline_max_bytes: int=0
		var max_bytes: int=0
		for i in range(240):
			var ok_a: bool=control.step_tick()
			var ok_b: bool=candidate.step_tick()
			check(ok_a and ok_b,"paired step")
			if not ok_a or not ok_b: break
			if candidate.tick<120 or candidate.tick%5!=0: continue
			var snapshot: PackedByteArray=var_to_bytes(candidate.race.get_state_snapshot())
			var rng: int=candidate.race.rng.state
			var before: String=Codec.sporting_hash(candidate.race,candidate.policy)
			var a: Dictionary=old.begin(candidate,epoch) if samples==0 else old.sample(candidate,epoch)
			var b: Dictionary=multi.begin(candidate,epoch) if samples==0 else multi.sample(candidate,epoch)
			var c: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok and c.ok,"accepted memory sample")
			check(var_to_bytes(old.view())==var_to_bytes(multi.view()),"39R1 exact memory parity")
			if samples>0:
				var start: int=Time.get_ticks_usec()
				var baseline_result: Dictionary=Legacy.assess(multi._history)
				baseline_elapsed+=Time.get_ticks_usec()-start
				baseline_max_bytes=maxi(baseline_max_bytes,var_to_bytes(baseline_result).size())
				start=Time.get_ticks_usec()
				var view: Dictionary=multi.multi_view()
				elapsed+=Time.get_ticks_usec()-start
				check(view.valid and not view.motion_authorized and not view.sporting_ready,"valid passive view")
				check(view.baseline==baseline_result.judgements,"exact baseline judgement")
				var raw: PackedByteArray=var_to_bytes(view)
				check(raw==var_to_bytes(mirror.multi_view()),"exact multi replay")
				max_bytes=maxi(max_bytes,raw.size())
				var ready: Dictionary={}
				for row in view.pairs:
					pair_samples+=1
					if row.planning_ready:
						multi_ready+=1
						if row.longitudinally_screened: screened_ready+=1
						ready[Vector2i(int(row.car_id),int(row.rival_id))]=float(row.evidence_s)
				for row in view.baseline:
					if row.planning_ready:
						base_ready+=1
						var key: Vector2i=Vector2i(int(row.car_id),int(row.rival_id))
						check(ready.has(key) and float(ready.get(key,-1.0))+0.000000001>=float(row.evidence_s),"original positive preserved")
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B hash")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"39R1 historical native hash")
		check(samples==25 and multi.view().drivers.size()==24,"complete matrix")
		check(multi_ready>=base_ready,"no baseline loss in aggregate")
		reports.append({"track":scenario.code,"seed":scenario.seed,"climate":scenario.climate,"samples":samples,"baseline_ready":base_ready,"multi_ready":multi_ready,"screened_ready":screened_ready,"pair_samples":pair_samples,"baseline_mean_usec":float(baseline_elapsed)/24.0,"multi_mean_usec":float(elapsed)/24.0,"baseline_max_bytes":baseline_max_bytes,"multi_max_bytes":max_bytes,"hash":end_hash})
	print("MULTI_RIVAL_LIVE_039R2_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("MULTI_RIVAL_LIVE_039R2_PASS")
	quit(0 if failures.is_empty() else 1)
