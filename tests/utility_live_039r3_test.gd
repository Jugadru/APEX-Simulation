extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Multi=preload("res://scripts/experimental/race_multi_rival_039r2.gd")
const Session=preload("res://scripts/experimental/race_utility_session_039r3.gd")
const Policy=preload("res://scripts/experimental/race_utility_policy_039r3.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("UTILITY_LIVE_039R3_FAIL ",label)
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
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","ready":35,"baseline":25,"screened":8,"pairs":524},{"code":"JPN","seed":123,"climate":"Chuva intensa","ready":1,"baseline":1,"screened":0,"pairs":703}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var old=Multi.new()
		var utility=Session.new()
		var mirror=Session.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var baseline_ready: int=0
		var multi_ready: int=0
		var screened_ready: int=0
		var pair_samples: int=0
		var selected: int=0
		var holds: int=0
		var baseline_holds: int=0
		var extra_selected: int=0
		var observation_usec: int=0
		var policy_usec: int=0
		var adapter_usec: int=0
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
			var b: Dictionary=utility.begin(candidate,epoch) if samples==0 else utility.sample(candidate,epoch)
			var c: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok and c.ok,"accepted sample")
			check(var_to_bytes(old.view())==var_to_bytes(utility.view()),"memory identical")
			if samples>0:
				var start: int=Time.get_ticks_usec()
				var observed: Dictionary=old.multi_view()
				observation_usec+=Time.get_ticks_usec()-start
				check(var_to_bytes(observed)==var_to_bytes(utility.multi_view()),"39R2 perception identical")
				start=Time.get_ticks_usec()
				var direct: Dictionary=Policy.evaluate(observed)
				policy_usec+=Time.get_ticks_usec()-start
				start=Time.get_ticks_usec()
				var view: Dictionary=utility.utility_view()
				adapter_usec+=Time.get_ticks_usec()-start
				check(view.valid and not view.motion_authorized and not view.sporting_ready,"valid passive intent")
				direct["epoch"]=epoch
				direct["last_tick"]=candidate.tick
				check(var_to_bytes(view)==var_to_bytes(direct),"same policy from accepted history")
				var raw: PackedByteArray=var_to_bytes(view)
				check(raw==var_to_bytes(mirror.utility_view()),"exact deterministic intent")
				max_bytes=maxi(max_bytes,raw.size())
				var pair_index: Dictionary={}
				for row in observed.pairs:
					pair_samples+=1
					pair_index[Vector2i(int(row.car_id),int(row.rival_id))]=row
					if row.planning_ready:
						multi_ready+=1
						if row.longitudinally_screened: screened_ready+=1
				for row in observed.baseline:
					if row.planning_ready: baseline_ready+=1
				check(view.decisions.size()==observed.baseline.size(),"all observed actors covered")
				for d in view.decisions:
					check(not d.motion_authorized and not d.sporting_ready,"decision no authority")
					var n: int=0
					for option in d.options:
						if option.eligible:
							n+=1
							var key: Vector2i=Vector2i(int(d.car_id),int(option.rival_id))
							var row: Dictionary=pair_index.get(key,{})
							check(row.get("unscreened_ready",false) and row.get("planning_ready",false) and not row.get("longitudinally_screened",true),"eligible option has unscreened evidence")
							check(int(option.score_milli)>Policy.HOLD_SCORE,"eligible exceeds hold")
					check(n<=1,"longitudinal screen permits at most one rival")
					if d.intent=="observe_candidate":
						selected+=1
						if d.baseline_rival<0: extra_selected+=1
						check(n==1 and d.selected_rival==d.options[0].rival_id and d.options[0].eligible,"only highest eligible selected")
					else:
						holds+=1
						if d.baseline_rival>=0: baseline_holds+=1
						check(d.intent=="hold" and d.selected_rival==-1 and n==0,"explicit wait")
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no state mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B hash")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"historical native hash")
		check(samples==25 and utility.view().drivers.size()==24,"complete matrix")
		check(multi_ready==scenario.ready and baseline_ready==scenario.baseline and screened_ready==scenario.screened and pair_samples==scenario.pairs,"39R2 pinned perception counters")
		reports.append({"track":scenario.code,"seed":scenario.seed,"climate":scenario.climate,"samples":samples,"baseline_ready":baseline_ready,"multi_ready":multi_ready,"screened_ready":screened_ready,"pair_samples":pair_samples,"selected":selected,"holds":holds,"baseline_holds":baseline_holds,"extra_selected":extra_selected,"observation_mean_usec":float(observation_usec)/24.0,"policy_mean_usec":float(policy_usec)/24.0,"adapter_mean_usec":float(adapter_usec)/24.0,"utility_max_bytes":max_bytes,"hash":end_hash})
	print("UTILITY_LIVE_039R3_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("UTILITY_LIVE_039R3_PASS")
	quit(0 if failures.is_empty() else 1)
