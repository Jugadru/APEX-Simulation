extends SceneTree
const X=preload("res://scripts/experimental/race_metric_engine_shadow_039.gd")
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const I=preload("res://scripts/experimental/race_integrated_traffic_039.gd")
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("METRIC_ENGINE_SHADOW_FAIL ",label)
func _run() -> void:
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var bodies: Dictionary=I.asset_hypotheses()
	check(not directory.is_empty() and manifest.tracks.size()==15 and season.tracks.size()==20 and not bodies.is_empty(),"required inputs")
	var by_code: Dictionary={}
	for row in manifest.tracks:
		by_code[row.code]=row
	var reports: Array=[]
	var total_cases: int=0
	var total_vetoes: int=0
	var total_missing: int=0
	var total_eligible: int=0
	var total_inactive: int=0
	for track in season.tracks:
		var code: String=track.code
		var src: Dictionary={}
		if by_code.has(code):
			var row: Dictionary=by_code[code]
			src=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),str(manifest.source)+"@"+str(manifest.commit)+"/tracks/"+str(row.file))
		var ctx: Dictionary=X.prepare(track,src,bodies)
		check(not ctx.is_empty() and ctx.status==("hypothesis_ready" if by_code.has(code) else "missing_reference"),"explicit source status "+code)
		if ctx.is_empty():
			continue
		var observed=Race.new(season.teams,"Ferrari",42,{},track,{})
		var control=Race.new(season.teams,"Ferrari",42,{},track,{})
		observed.configure_weather("Seco")
		control.configure_weather("Seco")
		var sa=Replay.new()
		var sb=Replay.new()
		sa.attach(observed,{}, {},false)
		sb.attach(control,{}, {},false)
		sa.recorded_simulation_revision=Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION
		sb.recorded_simulation_revision=Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION
		sa.racecraft_audit_enabled=false
		sb.racecraft_audit_enabled=false
		var ids: Array=[]
		for car in control.cars:
			ids.append(int(car.id))
		ids.sort()
		var equality: bool=Codec.sporting_hash(observed,sa.policy)==Codec.sporting_hash(control,sb.policy)
		var complete: bool=true
		var immutable: bool=true
		var negative: bool=true
		var samples: int=0
		var eligible: int=0
		var inactive: int=0
		var missing: int=0
		var cases: int=0
		var vetoes: int=0
		var ctx_bytes: PackedByteArray=var_to_bytes(ctx)
		for tick in range(130):
			var sample: bool=tick in [120,124,129]
			var previous: Dictionary=observed.get_state_snapshot() if sample else {}
			if not sa.step_tick() or not sb.step_tick():
				complete=false
				break
			if not sample:
				continue
			var current: Dictionary=observed.get_state_snapshot()
			var frozen: PackedByteArray=var_to_bytes([previous,current])
			var hash_before: String=Codec.sporting_hash(observed,sa.policy)
			var rng_before: int=observed.rng.state
			var report: Dictionary=X.observe(ctx,previous,current,ids)
			complete=complete and report.status=="observed" and report.rows.size()==24 and report.eligible+report.inactive==24 and not report.motion_authorized and not report.sporting_ready
			if report.status!="observed":
				continue
			samples+=1
			eligible+=int(report.eligible)
			inactive+=int(report.inactive)
			missing+=int(report.missing)
			cases+=int(report.static_cases)
			vetoes+=int(report.static_vetoes)
			var reversed_ids: Array=ids.duplicate()
			reversed_ids.reverse()
			var shuffled: Dictionary=current.duplicate(true)
			shuffled.cars.reverse()
			immutable=immutable and X.observe(ctx,previous,shuffled,reversed_ids)==report and var_to_bytes([previous,current])==frozen and var_to_bytes(ctx)==ctx_bytes
			if tick==120:
				var bad_ids: Array=ids.duplicate()
				bad_ids[0]=bad_ids[1]
				var bad_frame: Dictionary=current.duplicate(true)
				bad_frame.track.code="WRONG"
				negative=X.observe(ctx,previous,current,bad_ids).status=="invalid" and X.observe(ctx,previous,bad_frame,ids).status=="invalid" and X.observe(ctx,current,previous,ids).status=="invalid"
			equality=equality and hash_before==Codec.sporting_hash(observed,sa.policy) and observed.rng.state==rng_before and hash_before==Codec.sporting_hash(control,sb.policy)
		var final_hash: String=Codec.sporting_hash(observed,sa.policy)
		equality=equality and final_hash==Codec.sporting_hash(control,sb.policy)
		check(complete and samples==3 and sa.tick==130 and sb.tick==130,"real consecutive tick coverage "+code)
		check(equality,"paired sporting hashes and RNG unchanged "+code)
		check(immutable,"snapshot order invariance and immutability "+code)
		check(negative,"malformed roster track and time rejected "+code)
		check(eligible>0 and eligible+inactive==72 and (cases==eligible*8 and missing==0 if by_code.has(code) else cases==0 and missing==eligible) and vetoes>=0 and vetoes<=cases,"eligible roster accounting "+code)
		reports.append({"code":code,"samples":samples,"ticks_per_engine":130,"eligible":eligible,"inactive":inactive,"missing":missing,"static_cases":cases,"static_vetoes":vetoes,"same_sporting_hash":equality,"final_hash":final_hash,"sporting_ready":false,"motion_authorized":false})
		total_cases+=cases
		total_vetoes+=vetoes
		total_missing+=missing
		total_eligible+=eligible
		total_inactive+=inactive
	check(reports.size()==20 and total_eligible+total_inactive==1440 and total_cases==(total_eligible-total_missing)*8 and total_missing>0,"full calendar accounting")
	print("METRIC_ENGINE_SHADOW_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"tracks":reports,"ticks_both_engines":5200,"snapshots":60,"eligible":total_eligible,"inactive":total_inactive,"missing":total_missing,"static_cases":total_cases,"static_vetoes":total_vetoes,"sporting_ready":false,"motion_authorized":false}))
	if failures.is_empty(): print("METRIC_ENGINE_SHADOW_PASS")
	quit(0 if failures.is_empty() else 1)
