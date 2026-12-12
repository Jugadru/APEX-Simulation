extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_adaptive_defense_session_039r7.gd")
const Receding=preload("res://scripts/experimental/race_receding_session_039r6.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("ADAPTIVE_DEFENSE_LIVE_039R7_FAIL ",label)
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
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","paired":639,"abstain":315,"unavailable":0},{"code":"JPN","seed":123,"climate":"Chuva intensa","paired":710,"abstain":290,"unavailable":4}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var old=Receding.new()
		var defense=Session.new()
		var mirror=Session.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var calls: int=0
		var paired: int=0
		var compatible: int=0
		var unavailable: int=0
		var abstain: int=0
		var intents: Dictionary={"monitor":0,"hold_line":0,"consider_early_defense":0}
		var reasons: Dictionary={}
		var pursuers: int=0
		var nearest: int=0
		var forecasted: int=0
		var screened: int=0
		var cold: int=0
		var warm: int=0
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
			var b: Dictionary=defense.begin(candidate,epoch) if samples==0 else defense.sample(candidate,epoch)
			var c: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok and c.ok,"accepted sample")
			check(var_to_bytes(old.view())==var_to_bytes(defense.view()),"memory unchanged")
			if samples>0 and candidate.tick<=230:
				var prior: Dictionary=old.replan_view()
				check(var_to_bytes(prior)==var_to_bytes(defense.replan_view()),"exact replan parity")
				for d in prior.drivers:
					if d.status=="abstain": abstain+=1
					for cmp in d.comparisons:
						if cmp.comparable:
							paired+=1
							compatible+=int(cmp.splice_compatible)
						else: unavailable+=1
				var start: int=Time.get_ticks_usec()
				var result: Dictionary=defense.defense_view()
				cold+=Time.get_ticks_usec()-start
				calls+=1
				var raw: PackedByteArray=var_to_bytes(result)
				start=Time.get_ticks_usec()
				var cached: Dictionary=defense.defense_view()
				warm+=Time.get_ticks_usec()-start
				check(var_to_bytes(cached)==raw and var_to_bytes(mirror.defense_view())==raw,"cache and independent determinism")
				max_bytes=maxi(max_bytes,raw.size())
				check(result.valid and result.drivers.size()==24 and not result.motion_authorized and not result.sporting_ready and not result.lateral_coverage,"all drivers passive")
				check(result.geometry_status=="blocked_unverified_metric_pose" and absf(float(result.observed_until_s)-float(candidate.race.get_state_snapshot().time))<0.000001,"causal geometry blocked")
				for d in result.drivers:
					check(intents.has(d.intent) and not d.motion_authorized and not d.sporting_ready,"valid intent")
					intents[d.intent]+=1
					reasons[d.reason]=int(reasons.get(d.reason,0))+1
					if not d.threats.is_empty():
						nearest+=1
						check(d.nearest_id==d.threats[0].pursuer_id and d.intent==d.threats[0].decision.intent,"nearest aggregate")
					var last_gap: float=-1.0
					var early: int=0
					for t in d.threats:
						pursuers+=1
						forecasted+=int(t.forecast_available)
						screened+=int(t.screened)
						check(float(t.gap_m)>=last_gap and float(t.gap_m)<=60.0 and t.pursuer_id!=d.car_id,"canonical rear pairs")
						last_gap=float(t.gap_m)
						check(not t.decision.motion_authorized and not t.decision.sporting_ready,"passive pair")
						if t.decision.intent=="consider_early_defense":
							early+=1
							check(not t.screened and t.position_target and t.forecast_available and float(t.lower_gap_m)>8.0 and float(t.gap_m)>11.5 and float(t.gap_m)<36.0,"all defensive gates")
					check(early<=1 and early==int(d.intent=="consider_early_defense"),"one or zero diagnostic intents")
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"historical hash")
		check(samples==25 and calls==22,"complete matrix")
		check(paired==scenario.paired and abstain==scenario.abstain and unavailable==scenario.unavailable and compatible==0,"39R6 pinned continuity")
		check(int(intents.monitor)+int(intents.hold_line)+int(intents.consider_early_defense)==calls*24,"intent accounting")
		check(pursuers>=nearest and pursuers>0 and forecasted>0,"rear coverage")
		reports.append({"track":scenario.code,"climate":scenario.climate,"samples":samples,"pursuer_pairs":pursuers,"nearest_pairs":nearest,"additional_pairs":pursuers-nearest,"forecasted":forecasted,"forecast_abstentions":pursuers-forecasted,"screened":screened,"intents":intents,"reasons":reasons,"cold_mean_usec":float(cold)/maxf(1.0,float(calls)),"cached_mean_usec":float(warm)/maxf(1.0,float(calls)),"max_output_bytes":max_bytes,"hash":end_hash})
	print("ADAPTIVE_DEFENSE_LIVE_039R7_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("ADAPTIVE_DEFENSE_LIVE_039R7_PASS")
	quit(0 if failures.is_empty() else 1)
