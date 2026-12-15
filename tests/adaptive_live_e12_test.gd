extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_multi_agent_session_039r9.gd")
const Estimator=preload("res://scripts/experimental/race_adaptive_estimator_e12.gd")
const Memory=preload("res://scripts/experimental/race_battle_memory_039r1.gd")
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
		printerr("ADAPTIVE_LIVE_E12_FAIL ",label)
func make_session(data: Dictionary,track: Dictionary,seed: int,climate: String):
	var race=Race.new(data.teams,"Ferrari",seed,{},track,{})
	race.configure_weather(climate)
	var session=Replay.new()
	session.attach(race,{},{},false)
	session.recorded_simulation_revision=Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION
	session.racecraft_audit_enabled=false
	return session
# Same absolute progress-equivalent coordinate for each accepted history.
# No alternative state enters the inherited observer or sporting engine.
func histories(frames: Array) -> Dictionary:
	var out: Dictionary={}
	for frame in frames:
		var lap: float=float(frame.track.lap_km)*1000.0
		for car in frame.cars:
			if not out.has(car.id): out[car.id]=[]
			out[car.id].append({"t":float(frame.time),"x":float(car.progress)*lap,"active":ActiveE1._active(car)})
	return out

func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var reports: Array=[]
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","stride":5,"pinned":"f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91"},{"code":"JPN","seed":123,"climate":"Chuva intensa","stride":5,"pinned":"67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"},{"code":"ITA","seed":71,"climate":"Seco","stride":1,"pinned":""},{"code":"JPN","seed":91,"climate":"Chuva intensa","stride":2,"pinned":""}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var observer=Session.new()
		var memory=Memory.new()
		var epoch: String="e12-"+str(scenario.code)
		var stride: int=scenario.stride
		var states: Dictionary={}
		var previous: Dictionary={}
		var samples: int=0
		var invalid: int=0
		var unqualified: int=0
		var qualified: int=0
		var switches: int=0
		var attempted: int=0
		var common: int=0
		var timings: int=0
		var chosen: Dictionary={}
		var methods: Dictionary={}
		for name in ["baseline","adaptive"]:
			methods[name]={"comparable":0,"unavailable":0,"compatible":0,"veto":0,"unknown":0,"no_sampled_veto":0,"common_abs_s":0.0,"common_abs_v":0.0,"common_abs_a":0.0,"common_compatible":0}
		for i in range(240):
			var ok_a: bool=control.step_tick()
			var ok_b: bool=candidate.step_tick()
			check(ok_a and ok_b,"paired step")
			if not ok_a or not ok_b: break
			if candidate.tick<120 or (candidate.tick-120)%stride!=0: continue
			var snapshot: PackedByteArray=var_to_bytes(candidate.race.get_state_snapshot())
			var rng: int=candidate.race.rng.state
			var before: String=Codec.sporting_hash(candidate.race,candidate.policy)
			var a: Dictionary=observer.begin(candidate,epoch,stride) if samples==0 else observer.sample(candidate,epoch)
			var b: Dictionary=memory.begin(candidate,epoch,stride) if samples==0 else memory.sample(candidate,epoch)
			check(a.ok and b.ok,"accepted sample")
			if not a.ok or not b.ok: break
			var lifecycle: PackedByteArray=var_to_bytes(observer.abort_view())
			var saved_memory: PackedByteArray=var_to_bytes(observer.view())
			check(saved_memory==var_to_bytes(memory.view()),"old memory parity")
			var hs: Dictionary=histories(observer._history)
			var prediction: Dictionary=Session.assess_prediction(observer._history)
			var peers: Dictionary={}
			var missing: Dictionary={}
			if prediction.valid:
				for p in prediction.predictions:
					if not peers.has(p.car_id): peers[p.car_id]=[]
					peers[p.car_id].append(p)
				for p in prediction.abstentions: missing[p.car_id]=int(missing.get(p.car_id,0))+1
			var latest: Dictionary=observer._history[-1]
			var wet: float=float(latest.weather.wetness_factor)
			var lim: Dictionary=LongitudinalE1.limits(wet)
			var current: Dictionary={}
			var start: int=Time.get_ticks_usec()
			for id in hs:
				var state: Dictionary=states.get(id,Estimator.initial())
				current[id]=Estimator.advance(state,hs[id])
			timings+=Time.get_ticks_usec()-start
			for id in hs:
				var state: Dictionary=states.get(id,Estimator.initial())
				var result: Dictionary=current[id]
				check(result.ok and not result.motion_authorized and not result.sporting_ready,"passive estimate")
				check(var_to_bytes(result)==var_to_bytes(Estimator.advance(state,hs[id])),"deterministic replay")
				if not result.valid: invalid+=1
				elif not result.qualified: unqualified+=1
				else:
					qualified+=1
					chosen[result.selected]=int(chosen.get(result.selected,0))+1
				if int(result.state.switches)>int(state.switches):
					switches+=1
					check(state.streak==1 and result.state.incumbent==state.challenger,"hysteretic switch")
				var prior: Dictionary=previous.get(id,{})
				if prior.get("qualified",false) and result.qualified and prediction.valid:
					var samples_for_car: Array=hs[id]
					var elapsed: float=float(samples_for_car[-1].t)-float(samples_for_car[-2].t)
					var advance: float=float(samples_for_car[-1].x)-float(samples_for_car[-2].x)
					for target in [lim.brake_target,0.0,lim.gain_target]:
						attempted+=1
						var pair: Dictionary={}
						for name in ["baseline","adaptive"]:
							var x: Dictionary=prior.selected_state if name=="adaptive" else prior.methods.baseline
							var y: Dictionary=result.selected_state if name=="adaptive" else result.methods.baseline
							var first: Dictionary=LongitudinalE1.candidate(x.v,x.a,target,wet)
							var second: Dictionary=LongitudinalE1.candidate(y.v,y.a,target,wet)
							var c: Dictionary=CompareE1.compare(first,second,advance,elapsed,wet,peers.get(id,[]),int(missing.get(id,0)))
							pair[name]=c
							var d: Dictionary=methods[name]
							if not c.comparable:
								d.unavailable+=1
								continue
							d.comparable+=1
							d.compatible+=int(c.splice_compatible)
							d[c.fresh_screen.status]+=1
							check(not c.motion_authorized and not c.sporting_ready,"unchanged sporting block")
							check(c.splice_compatible==(absf(c.seam_error.position_m)<=CompareE1.SEAM_TOL and absf(c.seam_error.speed_mps)<=CompareE1.SEAM_TOL and absf(c.seam_error.accel_mps2)<=CompareE1.SEAM_TOL),"strict C2")
						if pair.baseline.comparable and pair.adaptive.comparable:
							common+=1
							for name in ["baseline","adaptive"]:
								var d: Dictionary=methods[name]
								var c: Dictionary=pair[name]
								d.common_abs_s+=absf(c.seam_error.position_m)
								d.common_abs_v+=absf(c.seam_error.speed_mps)
								d.common_abs_a+=absf(c.seam_error.accel_mps2)
								d.common_compatible+=int(c.splice_compatible)
				states[id]=result.state
			previous=current
			check(saved_memory==var_to_bytes(observer.view()) and lifecycle==var_to_bytes(observer.abort_view()),"memory and lifecycle unchanged")
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B")
		if not str(scenario.pinned).is_empty(): check(end_hash==scenario.pinned,"historical hash")
		check(samples==int(120.0/stride)+1,"complete cadence matrix")
		check(invalid+unqualified+qualified==samples*24,"qualification accounting")
		for name in methods:
			var d: Dictionary=methods[name]
			check(d.comparable+d.unavailable==attempted,"arm accounting")
			check(d.veto+d.unknown+d.no_sampled_veto==d.comparable,"screen accounting")
		reports.append({"track":scenario.code,"seed":scenario.seed,"stride":stride,"climate":scenario.climate,"samples":samples,"invalid":invalid,"unqualified":unqualified,"qualified":qualified,"switches":switches,"chosen":chosen,"attempted":attempted,"common_comparable":common,"methods":methods,"estimation_mean_usec":float(timings)/maxf(1.0,float(samples)),"hash":end_hash})
	print("ADAPTIVE_LIVE_E12_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("ADAPTIVE_LIVE_E12_PASS")
	quit(0 if failures.is_empty() else 1)
