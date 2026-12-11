extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_trajectory_session_039r5.gd")
const Prediction=preload("res://scripts/experimental/race_prediction_session_039r4.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("TRAJECTORY_LIVE_039R5_FAIL ",label)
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
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","selected":26,"holds":550,"pairs":437,"abstentions":61},{"code":"JPN","seed":123,"climate":"Chuva intensa","selected":1,"holds":575,"pairs":605,"abstentions":51}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var old=Prediction.new()
		var planner=Session.new()
		var mirror=Session.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var selected: int=0
		var holds: int=0
		var pairs: int=0
		var abstentions: int=0
		var driver_abstentions: int=0
		var arms: int=0
		var statuses: Dictionary={"veto":0,"unknown":0,"no_sampled_veto":0}
		var counts: Dictionary={"lift_brake":statuses.duplicate(),"neutral":statuses.duplicate(),"gain":statuses.duplicate()}
		var elapsed: int=0
		var calls: int=0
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
			var b: Dictionary=planner.begin(candidate,epoch) if samples==0 else planner.sample(candidate,epoch)
			var c: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok and c.ok,"accepted sample")
			check(var_to_bytes(old.view())==var_to_bytes(planner.view()),"memory identical")
			if samples>0:
				var utility: Dictionary=old.utility_view()
				check(var_to_bytes(utility)==var_to_bytes(planner.utility_view()),"utility identical")
				for d in utility.decisions:
					if d.intent=="observe_candidate": selected+=1
					else: holds+=1
				if candidate.tick<=230:
					var prediction: Dictionary=old.prediction_view()
					check(var_to_bytes(prediction)==var_to_bytes(planner.prediction_view()),"prediction identical")
					pairs+=prediction.predictions.size()
					abstentions+=prediction.abstentions.size()
					var start: int=Time.get_ticks_usec()
					var view: Dictionary=planner.trajectory_view()
					elapsed+=Time.get_ticks_usec()-start
					calls+=1
					check(view.valid and not view.motion_authorized and not view.sporting_ready and not view.rear_and_lateral_coverage,"passive geometry blocked")
					check(view.geometry_status=="blocked_unverified_metric_pose","no metric pose")
					var raw: PackedByteArray=var_to_bytes(view)
					check(raw==var_to_bytes(mirror.trajectory_view()),"deterministic candidates")
					max_bytes=maxi(max_bytes,raw.size())
					check(view.drivers.size()==24,"all drivers accounted")
					for d in view.drivers:
						check(not d.motion_authorized and not d.sporting_ready,"driver no authority")
						if d.status=="abstain":
							driver_abstentions+=1
							check(d.arms.is_empty(),"abstention no trajectory")
							continue
						check(d.arms.size()==3 and d.geometry_status=="blocked_unverified_metric_pose","three diagnostic arms")
						check(absf(float(d.observed_until_s)-float(candidate.race.get_state_snapshot().time))<0.000001,"causal state")
						for arm in d.arms:
							arms+=1
							check(not arm.motion_authorized and not arm.sporting_ready and not arm.screen.motion_authorized,"no actuation")
							check(statuses.has(arm.screen.status),"screen classification")
							statuses[arm.screen.status]+=1
							counts[arm.name][arm.screen.status]+=1
							if arm.screen.status=="no_sampled_veto":
								check(arm.within_proxy_limits and d.forward_abstentions==0 and d.forward_forecasts>0 and float(arm.screen.min_sample_gap_m)>8.0,"positive diagnostic requires evidence")
							if not arm.within_proxy_limits: check(arm.screen.status=="veto","kinematic veto")
							if arm.within_proxy_limits:
								check(arm.points.size()==4 and arm.points[0].progress_distance_m==0.0 and arm.points[0].speed_proxy_mps==d.speed_proxy_mps,"start state continuous")
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B hash")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"historical hash")
		check(samples==25 and calls==22 and planner.view().drivers.size()==24,"complete matrix")
		check(selected==scenario.selected and holds==scenario.holds,"39R3 pinned intentions")
		check(pairs==scenario.pairs and abstentions==scenario.abstentions,"39R4 pinned prediction counts")
		check(arms>0 and arms==3*(calls*24-driver_abstentions),"driver accounting")
		check(arms==int(statuses.veto)+int(statuses.unknown)+int(statuses.no_sampled_veto),"arm accounting")
		reports.append({"track":scenario.code,"seed":scenario.seed,"climate":scenario.climate,"samples":samples,"selected":selected,"holds":holds,"forecast_pairs":pairs,"forecast_abstentions":abstentions,"driver_abstentions":driver_abstentions,"arms":arms,"statuses":statuses,"by_option":counts,"mean_view_usec":float(elapsed)/maxf(1.0,float(calls)),"max_output_bytes":max_bytes,"hash":end_hash})
	print("TRAJECTORY_LIVE_039R5_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("TRAJECTORY_LIVE_039R5_PASS")
	quit(0 if failures.is_empty() else 1)
