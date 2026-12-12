extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_multi_agent_session_039r9.gd")
const Estimator=preload("res://scripts/experimental/race_causal_estimator_e1.gd")
const LongitudinalE1=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const CompareE1=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
const ActiveE1=preload("res://scripts/experimental/race_opportunity_observer.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("CAUSAL_LIVE_E1_FAIL ",label)
func make_session(data: Dictionary,track: Dictionary,seed: int,climate: String):
	var race=Race.new(data.teams,"Ferrari",seed,{},track,{})
	race.configure_weather(climate)
	var session=Replay.new()
	session.attach(race,{},{},false)
	session.recorded_simulation_revision=Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION
	session.racecraft_audit_enabled=false
	return session
# The accepted 39R.9 histories are read only. No alternative is fed into the planner.
func estimates(frames: Array) -> Dictionary:
	var out: Dictionary={}
	if frames.is_empty(): return out
	var lap: float=float(frames[-1].track.lap_km)*1000.0
	var histories: Dictionary={}
	for car in frames[-1].cars: histories[car.id]=[]
	var origin: Dictionary={}
	for frame in frames:
		for car in frame.cars:
			if not origin.has(car.id): origin[car.id]=float(car.progress)
			histories[car.id].append({"t":float(frame.time),"x":(float(car.progress)-float(origin[car.id]))*lap,"active":ActiveE1._active(car)})
	for id in histories: out[id]=Estimator.estimate(histories[id])
	return out

func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var reports: Array=[]
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","paired":639,"unavailable":0,"abstain":315},{"code":"JPN","seed":123,"climate":"Chuva intensa","paired":710,"unavailable":4,"abstain":290}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var observer=Session.new()
		var mirror=Session.new()
		var epoch: String="e1-"+str(scenario.code)
		var samples: int=0
		var calls: int=0
		var paired: int=0
		var unavailable: int=0
		var abstain: int=0
		var timing: int=0
		var stats: Dictionary={}
		for name in Estimator.METHODS:
			stats[name]={"attempted":0,"unavailable":0,"comparable":0,"compatible":0,"abs_s":0.0,"abs_v":0.0,"abs_a":0.0,"fresh_veto":0,"fresh_unknown":0,"fresh_no_sampled_veto":0}
		for i in range(240):
			var ok_a: bool=control.step_tick()
			var ok_b: bool=candidate.step_tick()
			check(ok_a and ok_b,"paired step")
			if not ok_a or not ok_b: break
			if candidate.tick<120 or candidate.tick%5!=0: continue
			var snapshot: PackedByteArray=var_to_bytes(candidate.race.get_state_snapshot())
			var rng: int=candidate.race.rng.state
			var before: String=Codec.sporting_hash(candidate.race,candidate.policy)
			var a: Dictionary=observer.begin(candidate,epoch) if samples==0 else observer.sample(candidate,epoch)
			var b: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok,"accepted sample")
			var memory: PackedByteArray=var_to_bytes(observer.view())
			var lifecycle: PackedByteArray=var_to_bytes(observer.abort_view())
			if samples>0 and candidate.tick<=230:
				var original: Dictionary=observer.replan_view()
				for row in original.drivers:
					if row.status=="abstain": abstain+=1
					for c in row.comparisons:
						if c.comparable:
							paired+=1
							check(not c.splice_compatible,"historical original incompatibility")
						else: unavailable+=1
				var start: int=Time.get_ticks_usec()
				var current: Dictionary=estimates(observer._history)
				var prior: Dictionary=estimates(observer._prior_window)
				timing+=Time.get_ticks_usec()-start
				check(var_to_bytes(current)==var_to_bytes(estimates(mirror._history)),"independent estimates")
				var tr: Dictionary=observer.trajectory_view()
				for row in tr.drivers:
					if row.status=="diagnostic_candidates":
						check(current[row.car_id].valid,"baseline support")
						var baseline: Dictionary=current[row.car_id].methods.baseline
						check(absf(baseline.v-row.speed_proxy_mps)<1e-8 and absf(baseline.a-row.accel_proxy_mps2)<1e-8,"baseline estimator equivalence")
				var prediction: Dictionary=Session.assess_prediction(observer._history)
				check(prediction.valid,"prediction available")
				var peers: Dictionary={}
				var missing: Dictionary={}
				for p in prediction.predictions:
					if not peers.has(p.car_id): peers[p.car_id]=[]
					peers[p.car_id].append(p)
				for p in prediction.abstentions: missing[p.car_id]=int(missing.get(p.car_id,0))+1
				var latest: Dictionary=observer._history[-1]
				var previous: Dictionary=observer._prior_window[-1]
				var wet: float=float(latest.weather.wetness_factor)
				var lim: Dictionary=LongitudinalE1.limits(wet)
				var elapsed: float=float(latest.time)-float(previous.time)
				var previous_cars: Dictionary=ActiveE1._index(previous)
				for car in latest.cars:
					var id: int=car.id
					var raw_advance: float=(float(car.progress)-float(previous_cars[id].progress))*float(latest.track.lap_km)*1000.0
					for name in Estimator.METHODS:
						var d: Dictionary=stats[name]
						for target in [lim.brake_target,0.0,lim.gain_target]:
							d.attempted+=1
							if raw_advance<0.0 or not current[id].valid or not prior[id].valid or not current[id].methods[name].valid or not prior[id].methods[name].valid:
								d.unavailable+=1
								continue
							var x: Dictionary=prior[id].methods[name]
							var y: Dictionary=current[id].methods[name]
							var first: Dictionary=LongitudinalE1.candidate(x.v,x.a,target,wet)
							var second: Dictionary=LongitudinalE1.candidate(y.v,y.a,target,wet)
							var c: Dictionary=CompareE1.compare(first,second,raw_advance,elapsed,wet,peers.get(id,[]),int(missing.get(id,0)))
							if not c.comparable:
								d.unavailable+=1
								continue
							d.comparable+=1
							d.compatible+=int(c.splice_compatible)
							d.abs_s+=absf(c.seam_error.position_m)
							d.abs_v+=absf(c.seam_error.speed_mps)
							d.abs_a+=absf(c.seam_error.accel_mps2)
							var status: String="fresh_"+str(c.fresh_screen.status)
							d[status]+=1
							check(not c.motion_authorized and not c.sporting_ready,"no authority")
							check(c.splice_compatible==(absf(c.seam_error.position_m)<=CompareE1.SEAM_TOL and absf(c.seam_error.speed_mps)<=CompareE1.SEAM_TOL and absf(c.seam_error.accel_mps2)<=CompareE1.SEAM_TOL),"strict C2")
				calls+=1
			check(memory==var_to_bytes(observer.view()) and memory==var_to_bytes(mirror.view()),"memory identical")
			check(lifecycle==var_to_bytes(observer.abort_view()) and lifecycle==var_to_bytes(mirror.abort_view()),"lifecycle identical")
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned and end_hash==Codec.sporting_hash(control.race,control.policy),"sporting historical hash")
		check(samples==25 and calls==22,"complete matrix")
		check(paired==scenario.paired and unavailable==scenario.unavailable and abstain==scenario.abstain,"original replan exact counts")
		for name in Estimator.METHODS:
			var d: Dictionary=stats[name]
			check(d.attempted==calls*24*3 and d.comparable+d.unavailable==d.attempted,"attempt accounting")
			check(d.fresh_veto+d.fresh_unknown+d.fresh_no_sampled_veto==d.comparable,"screen accounting")
		reports.append({"track":scenario.code,"climate":scenario.climate,"samples":samples,"original_paired":paired,"original_unavailable":unavailable,"original_abstain":abstain,"stats":stats,"estimation_mean_usec":float(timing)/maxf(1.0,float(calls)),"hash":end_hash})
	print("CAUSAL_LIVE_E1_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("CAUSAL_LIVE_E1_PASS")
	quit(0 if failures.is_empty() else 1)
