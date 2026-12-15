extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_multi_agent_session_039r9.gd")
const Abort=preload("res://scripts/experimental/race_safe_abort_session_039r8.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("MULTI_AGENT_LIVE_039R9_FAIL ",label)
func make_session(data: Dictionary,track: Dictionary,seed: int,climate: String):
	var race=Race.new(data.teams,"Ferrari",seed,{},track,{})
	race.configure_weather(climate)
	var session=Replay.new()
	session.attach(race,{},{},false)
	session.recorded_simulation_revision=Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION
	session.racecraft_audit_enabled=false
	return session
func reference(proposals: Array) -> Array:
	var out: Array=[]
	for i in range(proposals.size()):
		var a: Dictionary=proposals[i]
		if not a.qualified_for_audit: continue
		for j in range(i+1,proposals.size()):
			var b: Dictionary=proposals[j]
			if not b.qualified_for_audit: continue
			var label: String=""
			if a.car_id==b.rival_id and b.car_id==a.rival_id: label="reciprocal"
			elif a.rival_id==b.rival_id: label="shared_target"
			elif a.car_id==b.rival_id or b.car_id==a.rival_id: label="chain"
			if not label.is_empty(): out.append({"actor_a":a.car_id,"actor_b":b.car_id,"kind":label,"physical_conflict_certified":false})
	return out
func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var reports: Array=[]
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","rear":498,"forecasted":437,"idle":586,"building":7,"cooldown":7,"resets":7},{"code":"JPN","seed":123,"climate":"Chuva intensa","rear":656,"forecasted":605,"idle":600,"building":0,"cooldown":0,"resets":0}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var baseline=Abort.new()
		var planner=Session.new()
		var mirror=Session.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var calls: int=0
		var edges: int=0
		var forecasted: int=0
		var proposals: int=0
		var qualified: int=0
		var conflicts: int=0
		var group_count: int=0
		var largest: int=0
		var indexed_checks: int=0
		var exhaustive_checks: int=0
		var phases: Dictionary={"idle":0,"building":0,"active":0,"cooldown":0}
		var resets: int=0
		var elapsed: int=0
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
			var a: Dictionary=baseline.begin(candidate,epoch) if samples==0 else baseline.sample(candidate,epoch)
			var b: Dictionary=planner.begin(candidate,epoch) if samples==0 else planner.sample(candidate,epoch)
			var c: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok and c.ok,"accepted sample")
			var state: Dictionary=baseline.abort_view()
			check(var_to_bytes(state)==var_to_bytes(planner.abort_view()),"lifecycle parity")
			check(var_to_bytes(baseline.view())==var_to_bytes(planner.view()),"memory parity")
			resets=0
			for d in state.drivers:
				phases[d.phase]+=1
				resets+=int(d.resets)
				check(d.opened==0 and d.cancelled==0,"historical no active episode")
			if samples>0 and candidate.tick<=230:
				var start: int=Time.get_ticks_usec()
				var g: Dictionary=planner.graph_view()
				elapsed+=Time.get_ticks_usec()-start
				start=Time.get_ticks_usec()
				var cached: Dictionary=planner.graph_view()
				warm+=Time.get_ticks_usec()-start
				var raw: PackedByteArray=var_to_bytes(g)
				check(raw==var_to_bytes(cached) and raw==var_to_bytes(mirror.graph_view()),"cache and independent determinism")
				max_bytes=maxi(max_bytes,raw.size())
				check(g.valid and g.audit_only and not g.motion_authorized and not g.sporting_ready and not g.lateral_coverage and g.last_tick==candidate.tick,"causal passive graph")
				check(g.geometry_status=="blocked_unverified_metric_pose","geometry blocked")
				var rear: Dictionary=baseline.defense_view()
				check(var_to_bytes(rear)==var_to_bytes(planner.defense_view()),"rear parity")
				var observed: Dictionary={}
				for d in rear.drivers:
					for t in d.threats: observed[str(t.pursuer_id)+":"+str(d.car_id)]=t
				check(g.edges.size()==observed.size(),"one edge per observed pair")
				for e in g.edges:
					var key: String=str(e.pursuer_id)+":"+str(e.defender_id)
					check(observed.has(key),"edge observed not invented")
					if observed.has(key):
						var t: Dictionary=observed[key]
						check(e.gap_m==t.gap_m and e.forecast_available==t.forecast_available and e.screened==t.screened and e.position_target==t.position_target,"edge evidence preserved")
					forecasted+=int(e.forecast_available)
				var prior: Dictionary={}
				for d in state.drivers: prior[d.car_id]=d
				for p in g.proposals:
					var input_row: Dictionary=prior[p.car_id].input
					check(p.rival_id==input_row.rival_id and p.kind==input_row.kind and p.upstream_ready==input_row.ready and p.phase==prior[p.car_id].phase,"proposal exactly inherited")
					check(p.qualified_for_audit==(p.upstream_ready and p.observed_pair),"qualification accounted")
				check(g.conflicts==reference(g.proposals),"exhaustive conflict parity")
				check(g.indexed_pair_checks==g.conflicts.size() and g.indexed_pair_checks<=g.all_pairs_reference_checks,"no redundant pair comparison")
				var members: Dictionary={}
				for group in g.groups:
					largest=maxi(largest,group.size())
					for id in group:
						check(not members.has(id),"disjoint components")
						members[id]=true
				check(members.size()+int(g.isolated)==24,"component accounting")
				for d in state.drivers:
					var local: Dictionary=planner.local_agent_view(d.car_id)
					check(local.valid and local.own==d and local.rear_observed and not local.has("conflicts") and not local.has("proposals") and not local.motion_authorized,"only own intent")
					for e in local.rear_observations:
						check(observed.has(str(e.pursuer_id)+":"+str(d.car_id)),"own rear observation only")
				calls+=1
				edges+=g.edges.size()
				proposals+=g.proposals.size()
				qualified+=int(g.qualified_proposals)
				conflicts+=g.conflicts.size()
				group_count+=g.groups.size()
				indexed_checks+=int(g.indexed_pair_checks)
				exhaustive_checks+=int(g.all_pairs_reference_checks)
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"historical hash")
		check(samples==25 and calls==22,"complete matrix")
		check(edges==scenario.rear and forecasted==scenario.forecasted,"39R7 pinned coverage")
		check(phases.idle==scenario.idle and phases.building==scenario.building and phases.cooldown==scenario.cooldown and phases.active==0 and resets==scenario.resets,"39R8 pinned lifecycle")
		reports.append({"track":scenario.code,"climate":scenario.climate,"samples":samples,"edges":edges,"forecasted":forecasted,"proposals":proposals,"qualified":qualified,"conflicts":conflicts,"groups":group_count,"largest_group":largest,"indexed_checks":indexed_checks,"exhaustive_checks":exhaustive_checks,"phases":phases,"resets":resets,"graph_cold_mean_usec":float(elapsed)/maxf(1.0,float(calls)),"graph_cached_mean_usec":float(warm)/maxf(1.0,float(calls)),"max_output_bytes":max_bytes,"hash":end_hash})
	print("MULTI_AGENT_LIVE_039R9_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("MULTI_AGENT_LIVE_039R9_PASS")
	quit(0 if failures.is_empty() else 1)
