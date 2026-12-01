extends SceneTree
const S=preload("res://scripts/core/race_side_by_side_074.gd")
const L=preload("res://scripts/core/race_longitudinal_069.gd")
const B=preload("res://scripts/core/race_braking_intelligence_0731.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);printerr("074_FAIL ",label)
func car(id: int,p: float,lane: float) -> Dictionary:
	return {"id":id,"progress":p,"race_lane":lane,"pit_left":0.0,"finished":false,"skill":85.0,"risk_tolerance":55.0,"spatial_awareness":90.0,"defense_aggression":0.0,"attack_charge":0.0,"combat_state":"clear","combat_target_id":-1,"combat_attempts":0,"combat_pass_pending":false,"combat_hesitation_s":0.0,"wear":0.0,"combat_cooldown":0.0,"race_defending_against":-1,"race_defense_line":lane}
func fixture() -> void:
	var a: Dictionary=car(1,0.35,-1.6)
	var b: Dictionary=car(2,0.354,1.6)
	var grid: Array=[a,b]
	var intents: Dictionary={1:{"state":"clear","target":-1,"defending":-1,"goal":0.0,"pace":80.0,"independent_memory":{"wanted":-1.4}},2:{"state":"clear","target":-1,"defending":-1,"goal":0.0,"pace":80.0,"independent_memory":{"wanted":1.4}}}
	var limits: Dictionary={1:2.95,2:2.95}
	var pairs: Dictionary=S.pair_frame(grid,intents,limits,limits,{},1000.0,0.2)
	check(pairs.size()==2 and int(pairs[1].rival)==2 and int(pairs[2].rival)==1,"bilateral pair")
	S.hold(pairs,intents)
	check(float(intents[1].goal)==-1.6 and float(intents[2].goal)==1.6 and float(intents[1].pace)==80.0,"hold without pace bonus")
	a[S.KEY]=pairs[1];b[S.KEY]=pairs[2]
	b.progress=0.359
	pairs=S.pair_frame(grid,intents,limits,limits,{},1000.0,0.2)
	check(pairs.size()==2 and float(pairs[1].duration_s)>0.2,"retention beyond original overlap")
	check(S.pair_frame(grid,intents,limits,limits,{2:true},1000.0,0.2).is_empty(),"narrowing releases pair")
	var track: Dictionary={"code":"TEST","lap_km":1.0,"race_width_m":14.0,"overtake_zones":[[0.0,1.0]]}
	var metrics: Dictionary={1:{"target":80.0,"decision_pace":80.0,"line_load":0.5,"ahead_load":0.5},2:{"target":80.0,"decision_pace":80.0,"line_load":0.5,"ahead_load":0.5}}
	var frozen: PackedByteArray=var_to_bytes([grid,metrics])
	var result: Dictionary=Space.plan(grid,metrics,0.2,track,{"length":1000.0},{},false,false,true,false,30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,true,true)
	check(not result[1].states[S.KEY].is_empty() and not result[2].states[S.KEY].is_empty(),"real RaceSpace retains pair")
	check(float(result[1].states.race_lane)==-1.6 and float(result[2].states.race_lane)==1.6,"real occupied lanes maintained")
	check(var_to_bytes([grid,metrics])==frozen,"frozen input unchanged")
	var after: Dictionary={1:{"progress":0.35,"states":{"race_lane":-1.6}},2:{"progress":0.359,"states":{"race_lane":1.6}}}
	var clear_pair: Dictionary=pairs.duplicate(true)
	clear_pair[1].clear_s=S.CLEAR_GRACE_S-0.2
	clear_pair[2].clear_s=S.CLEAR_GRACE_S-0.2
	check(S.settle(1,clear_pair,after,1000.0,0.2).is_empty() and S.settle(2,clear_pair,after,1000.0,0.2).is_empty(),"non-overlap grace expires symmetrically")
	a.erase(S.KEY);b.erase(S.KEY)
	check(S.pair_frame(grid,intents,limits,limits,{},1000.0,0.2).is_empty(),"no reacquisition without physical overlap")
	b.progress=0.354
	var third: Dictionary=car(3,0.352,0.0)
	intents[3]={"state":"clear","target":-1,"defending":-1,"goal":0.0}
	limits[3]=2.95
	check(S.pair_frame([a,b,third],intents,limits,limits,{},1000.0,0.2).is_empty(),"three-wide falls back to swept solver")
	b.progress=0.37
	check(S.pair_frame(grid,intents,limits,limits,{},1000.0,0.2).is_empty(),"natural separation releases pair")

func path_fixture() -> void:
	var curve: Dictionary={"legacy_factor":1.0,"load":0.8,"ahead_load":0.8,"mean":0.2,"progress":0.35,"corners":[{"apex":0.35,"severity":1.0,"direction":1.0,"brake_bins":8.0,"exit_bins":8.0}]}
	var inside: Dictionary=S.path_geometry(curve,1.6)
	var outside: Dictionary=S.path_geometry(curve,-1.6)
	check(float(inside.factor)<1.0 and float(outside.factor)>1.0,"opposed path lengths")
	curve.corners[0].direction=-1.0
	check(S.path_geometry(curve,1.6).line=="outside" and S.path_geometry(curve,-1.6).line=="inside","corner direction reverses inside/outside")
	curve.corners[0].direction=1.0
	var probe: Dictionary=car(1,0.35,1.6)
	probe[L.KEY]=60.0
	probe.tire="Médio"
	curve[B.KEY]=true
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var original: Dictionary=B.propose(probe,curve,15.0,1000.0,0.2,dry)
	var in_pair: Dictionary={"lane":1.6}
	var out_pair: Dictionary={"lane":-1.6}
	var in_motion: Dictionary=S.apply_path(probe,curve,original.duplicate(true),in_pair,0.2,dry)
	var out_motion: Dictionary=S.apply_path(probe,curve,original.duplicate(true),out_pair,0.2,dry)
	check(float(in_motion.speed_mps)<=float(original.speed_mps)+0.000001,"inner never increases physical speed")
	check(float(out_motion.speed_mps)==float(original.speed_mps) and float(out_pair.path_distance_delta_m)<0.0,"outer longer path not extra speed")
	print("074_PATH_FIXTURE ",JSON.stringify({"inside":inside,"outside":outside,"inside_motion":in_motion.distance_m,"outside_motion":out_motion.distance_m,"outside_centerline_delta":out_pair.path_distance_delta_m}))
# Isolate outside-pass causality in a synthetic sustained single-direction
# arc. The independent full Suzuka gate tests alternating corners.
# Both counterfactuals share the identical geometry and start; no scripted motion.
func outside_fixture(outer_faster: bool) -> Dictionary:
	var outer: Dictionary=car(1,0.350,-1.6)
	var inner: Dictionary=car(2,0.3501,1.6)
	outer.tire="Médio";inner.tire="Médio"
	outer[L.KEY]=70.0 if outer_faster else 60.0
	inner[L.KEY]=60.0 if outer_faster else 70.0
	var grid: Array=[outer,inner]
	var track: Dictionary={"code":"LAB_SUZUKA","lap_km":5.0,"race_width_m":14.0,"overtake_zones":[[0.0,1.0]]}
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var crossed: bool=false
	var completed: bool=false
	var inside_seen: bool=false
	var outside_seen: bool=false
	var safe: bool=true
	var max_overlap: float=0.0
	var crossing_trace: Array=[]
	for tick in range(80):
		var metrics: Dictionary={}
		for c in grid:
			var id: int=int(c.id)
			var pace: float=72.0 if (id==1)==outer_faster else 84.0
			var curve: Dictionary={"legacy_factor":1.0,"load":0.5,"ahead_load":0.5,"mean":0.3,"progress":float(c.progress),"corners":[{"apex":0.40,"severity":0.55,"direction":1.0,"brake_bins":32.0,"exit_bins":32.0}]}
			curve[B.KEY]=true
			metrics[id]={"target":pace,"decision_pace":pace,"line_load":0.5,"ahead_load":0.5,"line_ratio":float(c.race_lane)/2.95}
			metrics[id][L.KEY]=curve
		var old_gap: float=float(outer.progress)-float(inner.progress)
		var initial_geometry: Dictionary=S.path_geometry(metrics[1][L.KEY],float(outer.race_lane))
		if tick==0:
			check(str(initial_geometry.line)=="outside" and float(initial_geometry.factor)>1.0,"controlled fixture starts within real outside corner window")
		var result: Dictionary=Space.plan(grid,metrics,0.2,track,{"length":1000.0},dry,false,false,true,false,30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,true,true)
		for c in grid:
			var entry: Dictionary=result[int(c.id)]
			if float(entry.progress)<float(c.progress)-0.00000001: safe=false
			c.progress=entry.progress
			c.merge(entry.states,true)
		var gap: float=(float(outer.progress)-float(inner.progress))*1000.0
		var pair: Dictionary=outer.get(S.KEY,{})
		if not pair.is_empty():
			max_overlap=maxf(max_overlap,float(pair.overlap_s))
			inside_seen=inside_seen or str(pair.line)=="inside"
			outside_seen=outside_seen or str(pair.line)=="outside"
		if old_gap<=0.0 and gap>0.0:
			crossing_trace.append({"tick":tick,"before_gap_units":old_gap*1000.0,"after_gap_units":gap,"before_line":initial_geometry.line,"solver_line":str(pair.get("line","")),"progress":float(outer.progress),"overlap_s":float(pair.get("overlap_s",0.0))})
			if str(pair.get("line",""))=="outside" and str(initial_geometry.line)=="outside" and float(pair.get("overlap_s",0.0))>0.0: crossed=true
		if crossed and gap>=S.BODY: completed=true
		if not completed and absf(gap)<S.BODY and not pair.is_empty():
			check(str(pair.line)=="outside","single-direction arc retains outside classification while overlapping")
		if absf(gap)<S.BODY-0.00001 and absf(float(outer.race_lane)-float(inner.race_lane))<S.WIDTH-0.00001: safe=false
		if absf(gap)>S.RELEASE_GAP+2.0: break
	return {"crossed_outside":crossed,"completed":completed,"safe":safe,"outside_seen":outside_seen,"inside_seen":inside_seen,"max_overlap_s":max_overlap,"final_gap_units":(float(outer.progress)-float(inner.progress))*1000.0,"crossing_trace":crossing_trace}

func run() -> void:
	fixture()
	path_fixture()
	var fast: Dictionary=outside_fixture(true)
	var slow: Dictionary=outside_fixture(false)
	check(bool(fast.safe) and bool(slow.safe),"both pace counterfactuals remain safe")
	check(bool(fast.crossed_outside) and bool(fast.completed),"faster outside car completes pass via real solver")
	check(not bool(slow.crossed_outside) and not bool(slow.completed) and float(slow.final_gap_units)<=-S.BODY,"outside line does not guarantee a pass")
	print("074_OUTSIDE_PASS_FIXTURE ",JSON.stringify({"faster":fast,"slower":slow}))
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var track: Dictionary={}
	for t in data.tracks:
		if str(t.code)=="JPN": track=t;break
	check(not track.is_empty(),"Suzuka available")
	if track.is_empty(): quit(1);return
	var sessions: Array=[]
	for i in range(3):
		var session=Replay.new()
		session.attach(Race.new(data.teams,"Ferrari",74,{},track,{}),{}, {},i==0)
		if i<2: session.recorded_simulation_revision=Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION
		sessions.append(session)
	var observed: int=0
	var max_duration: float=0.0
	for tick in range(650):
		for session in sessions:
			if not session.step_tick(): check(false,"tick rejected")
		for c in sessions[0].race.cars:
			var pair: Dictionary=c.get(S.KEY,{})
			if not pair.is_empty():
				observed+=1
				max_duration=maxf(max_duration,float(pair.duration_s))
		for c in sessions[2].race.cars: check(not c.has(S.KEY),"047 historical state untouched")
	var expected: String=Codec.sporting_hash(sessions[0].race,sessions[0].policy)
	check(expected==Codec.sporting_hash(sessions[1].race,sessions[1].policy),"deterministic recording/live")
	var archive=Replay.new()
	var loaded: bool=archive.load_data(sessions[0].export_data())
	check(loaded,"048 archive import")
	if loaded:
		check(archive.seek(650) and archive.seek(150) and archive.seek(650) and archive.first_divergence<0,"048 seek")
		check(Codec.sporting_hash(archive.race,archive.policy)==expected,"048 archive hash")
	print("074_SMOKE_REPORT ",JSON.stringify({"observations":observed,"max_duration_s":max_duration,"hash":expected}))
	if failures.is_empty(): print("SIDE_BY_SIDE_074_PASS")
	quit(0 if failures.is_empty() else 1)
