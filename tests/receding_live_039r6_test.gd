extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_receding_session_039r6.gd")
const Trajectory=preload("res://scripts/experimental/race_trajectory_session_039r5.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("RECEDING_LIVE_039R6_FAIL ",label)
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
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","arms":894,"abstain":230,"veto":65,"unknown":261,"clear":568},{"code":"JPN","seed":123,"climate":"Chuva intensa","arms":954,"abstain":210,"veto":176,"unknown":57,"clear":721}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var old=Trajectory.new()
		var planner=Session.new()
		var mirror=Session.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var calls: int=0
		var arms: int=0
		var prior_abstain: int=0
		var prior_status: Dictionary={"veto":0,"unknown":0,"no_sampled_veto":0}
		var driver_abstain: int=0
		var unavailable: int=0
		var paired: int=0
		var compatible: int=0
		var fixed_limit_veto: int=0
		var fresh_limit_veto: int=0
		var transition: Dictionary={}
		var seam_abs: Array[float]=[0.0,0.0,0.0]
		var cold_usec: int=0
		var warm_usec: int=0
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
			if samples>0 and candidate.tick<=230:
				var base: Dictionary=old.trajectory_view()
				check(var_to_bytes(base)==var_to_bytes(planner.trajectory_view()),"39R5 exact trajectory")
				for d in base.drivers:
					if d.status=="abstain": prior_abstain+=1
					for arm in d.arms:
						arms+=1
						prior_status[arm.screen.status]+=1
				var start: int=Time.get_ticks_usec()
				var view: Dictionary=planner.replan_view()
				cold_usec+=Time.get_ticks_usec()-start
				calls+=1
				check(view.valid and not view.motion_authorized and not view.sporting_ready and view.geometry_status=="blocked_unverified_metric_pose" and not view.rear_and_lateral_coverage,"geometry blocked")
				var raw: PackedByteArray=var_to_bytes(view)
				check(raw==var_to_bytes(mirror.replan_view()),"deterministic independent observer")
				start=Time.get_ticks_usec()
				var cached: Dictionary=planner.replan_view()
				warm_usec+=Time.get_ticks_usec()-start
				check(var_to_bytes(cached)==raw,"cached exact")
				max_bytes=maxi(max_bytes,raw.size())
				check(view.drivers.size()==24 and view.previous_tick==candidate.tick-5,"bounded causal comparison")
				for d in view.drivers:
					check(not d.motion_authorized and not d.sporting_ready,"driver no authority")
					if d.status=="abstain":
						driver_abstain+=1
						check(d.comparisons.is_empty(),"no stale comparison")
						continue
					check(d.comparisons.size()==3,"all arms")
					for cmp in d.comparisons:
						check(not cmp.motion_authorized and not cmp.sporting_ready,"no arm authority")
						if not cmp.comparable:
							unavailable+=1
							continue
						paired+=1
						compatible+=int(cmp.splice_compatible)
						fixed_limit_veto+=int(not cmp.fixed_within_latest_proxy_limits)
						fresh_limit_veto+=int(not cmp.fresh_within_latest_proxy_limits)
						check(cmp.fresh_within_latest_proxy_limits,"fresh proxy bounds")
						check(cmp.points.size()==2 and cmp.points[0].horizon_s==0.4 and cmp.points[1].horizon_s==1.0,"matched horizon")
						var e: Dictionary=cmp.seam_error
						check(cmp.splice_compatible==(absf(e.position_m)<=0.000001 and absf(e.speed_mps)<=0.000001 and absf(e.accel_mps2)<=0.000001),"seam not concealed")
						seam_abs[0]+=absf(e.position_m)
						seam_abs[1]+=absf(e.speed_mps)
						seam_abs[2]+=absf(e.accel_mps2)
						var key: String=str(cmp.fixed_screen.status)+"->"+str(cmp.fresh_screen.status)
						transition[key]=int(transition.get(key,0))+1
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"historical hash")
		check(samples==25 and calls==22,"complete matrix")
		check(arms==scenario.arms and prior_abstain==scenario.abstain and prior_status.veto==scenario.veto and prior_status.unknown==scenario.unknown and prior_status.no_sampled_veto==scenario.clear,"39R5 pinned counts")
		check(paired>0 and paired+unavailable==3*(calls*24-driver_abstain),"comparison accounting")
		var total: int=0
		for n in transition.values(): total+=int(n)
		check(total==paired,"transition accounting")
		var denom: float=maxf(1.0,float(paired))
		reports.append({"track":scenario.code,"climate":scenario.climate,"samples":samples,"prior_arms":arms,"driver_abstentions":driver_abstain,"unavailable_arms":unavailable,"paired":paired,"compatible":compatible,"fixed_limit_veto":fixed_limit_veto,"fresh_limit_veto":fresh_limit_veto,"transitions":transition,"mean_abs_seam_position_m":seam_abs[0]/denom,"mean_abs_seam_speed_mps":seam_abs[1]/denom,"mean_abs_seam_accel_mps2":seam_abs[2]/denom,"cold_mean_usec":float(cold_usec)/maxf(1.0,float(calls)),"cached_mean_usec":float(warm_usec)/maxf(1.0,float(calls)),"max_output_bytes":max_bytes,"hash":end_hash})
	print("RECEDING_LIVE_039R6_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("RECEDING_LIVE_039R6_PASS")
	quit(0 if failures.is_empty() else 1)
