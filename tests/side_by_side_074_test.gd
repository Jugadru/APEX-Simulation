extends SceneTree
const S=preload("res://scripts/core/race_side_by_side_074.gd")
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
	b.progress=0.37
	check(S.pair_frame(grid,intents,limits,limits,{},1000.0,0.2).is_empty(),"natural separation releases pair")
func run() -> void:
	fixture()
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
