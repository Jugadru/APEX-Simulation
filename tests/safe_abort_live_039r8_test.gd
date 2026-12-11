extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_safe_abort_session_039r8.gd")
const Defense=preload("res://scripts/experimental/race_adaptive_defense_session_039r7.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("SAFE_ABORT_LIVE_039R8_FAIL ",label)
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
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","rear":498,"forecasted":437,"monitor":115,"hold":410,"early":3},{"code":"JPN","seed":123,"climate":"Chuva intensa","rear":656,"forecasted":605,"monitor":43,"hold":485,"early":0}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var old=Defense.new()
		var planner=Session.new()
		var mirror=Session.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var calls: int=0
		var rear: int=0
		var forecasted: int=0
		var intents: Dictionary={"monitor":0,"hold_line":0,"consider_early_defense":0}
		var phases: Dictionary={"idle":0,"building":0,"active":0,"cooldown":0}
		var reasons: Dictionary={}
		var prev: Dictionary={}
		var opened: int=0
		var cancelled: int=0
		var resets: int=0
		var elapsed: int=0
		var read_usec: int=0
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
			var start: int=Time.get_ticks_usec()
			var b: Dictionary=planner.begin(candidate,epoch) if samples==0 else planner.sample(candidate,epoch)
			if samples>0: elapsed+=Time.get_ticks_usec()-start
			var c: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok and c.ok,"accepted sample")
			check(var_to_bytes(old.view())==var_to_bytes(planner.view()),"memory identical")
			start=Time.get_ticks_usec()
			var view: Dictionary=planner.abort_view()
			read_usec+=Time.get_ticks_usec()-start
			var raw: PackedByteArray=var_to_bytes(view)
			check(raw==var_to_bytes(mirror.abort_view()),"independent lifecycle deterministic")
			max_bytes=maxi(max_bytes,raw.size())
			check(view.valid and view.last_tick==candidate.tick and view.drivers.size()==24 and not view.motion_authorized and not view.sporting_ready and not view.lateral_coverage and view.geometry_status=="blocked_unverified_metric_pose","passive geometry blocked")
			for d in view.drivers:
				check(not d.motion_authorized and not d.sporting_ready and d.last_tick==candidate.tick,"driver passive")
				check(d.opened-d.cancelled==int(d.phase=="active"),"episode accounting")
				phases[d.phase]+=1
				reasons[d.reason]=int(reasons.get(d.reason,0))+1
				if prev.has(d.car_id):
					var prior: Dictionary=prev[d.car_id]
					check(d.opened>=prior.opened and d.cancelled>=prior.cancelled and d.resets>=prior.resets,"monotonic counters")
					opened+=int(d.opened)-int(prior.opened)
					cancelled+=int(d.cancelled)-int(prior.cancelled)
					resets+=int(d.resets)-int(prior.resets)
					if d.opened>prior.opened:
						check(prior.phase=="building" and d.phase=="active" and d.input.ready and d.kind==prior.kind and d.rival_id==prior.rival_id and int(d.last_tick)-int(d.since_tick)>=5,"fresh evidence opens")
					if d.cancelled>prior.cancelled:
						check(prior.phase=="active" and d.phase=="cooldown" and d.rival_id==-1 and d.blocked_until==candidate.tick+5,"atomic cancellation")
					if prior.phase=="active" and d.phase=="active":
						check(d.input.ready and d.input.continuation_compatible and d.rival_id==prior.rival_id and d.kind==prior.kind,"retention gated")
					if candidate.tick<int(prior.blocked_until):
						check(d.phase=="cooldown","recovery delay")
				prev[d.car_id]=d
			if samples>0 and candidate.tick<=230:
				var defense: Dictionary=old.defense_view()
				check(var_to_bytes(defense)==var_to_bytes(planner.defense_view()),"defense parity")
				check(var_to_bytes(old.replan_view())==var_to_bytes(planner.replan_view()),"replan parity")
				check(var_to_bytes(old.utility_view())==var_to_bytes(planner.utility_view()),"utility parity")
				for d in defense.drivers:
					intents[d.intent]+=1
					rear+=d.threats.size()
					for t in d.threats: forecasted+=int(t.forecast_available)
				calls+=1
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"historical hash")
		check(samples==25 and calls==22,"complete matrix")
		check(rear==scenario.rear and forecasted==scenario.forecasted and intents.monitor==scenario.monitor and intents.hold_line==scenario.hold and intents.consider_early_defense==scenario.early,"39R7 pinned counts")
		var total: int=0
		for n in phases.values(): total+=int(n)
		check(total==samples*24,"phase accounting")
		reports.append({"track":scenario.code,"climate":scenario.climate,"samples":samples,"phases":phases,"reasons":reasons,"opened":opened,"cancelled":cancelled,"resets":resets,"sample_mean_usec":float(elapsed)/maxf(1.0,float(samples-1)),"read_mean_usec":float(read_usec)/maxf(1.0,float(samples)),"max_output_bytes":max_bytes,"hash":end_hash})
	print("SAFE_ABORT_LIVE_039R8_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("SAFE_ABORT_LIVE_039R8_PASS")
	quit(0 if failures.is_empty() else 1)
