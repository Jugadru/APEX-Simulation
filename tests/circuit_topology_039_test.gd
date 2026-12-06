extends SceneTree
const T=preload("res://scripts/experimental/race_circuit_topology_039.gd")
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("CIRCUIT_TOPOLOGY_FAIL ",label)
func occupied(lo: float,hi: float) -> Dictionary:
	return {"low_m":lo,"high_m":hi,"unit":"laboratory_m","kind":"synthetic_occupied_height_interval","provenance":"synthetic complete occupancy"}
func _run() -> void:
	var square: Array=[Vector2(0,0),Vector2(10,0),Vector2(10,10),Vector2(0,10)]
	var bow: Array=[Vector2(0,0),Vector2(10,10),Vector2(0,10),Vector2(10,0)]
	var a: Dictionary=T.audit_chords(square)
	var b: Dictionary=T.audit_chords(bow)
	check(a.status=="inventoried" and a.pairs==2 and a.crossings.is_empty() and a.ambiguous.is_empty(),"simple loop")
	check(b.status=="inventoried" and b.crossings.size()==1 and b.ambiguous.is_empty(),"bow tie crossing")
	if b.crossings.size()!=1:
		quit(1)
		return
	var c: Dictionary=b.crossings[0]
	check(c.edge_a==0 and c.edge_b==2 and absf(c.u-0.5)<0.000000001 and absf(c.v-0.5)<0.000000001 and absf(c.x_m-5.0)<0.000000001 and absf(c.y_m-5.0)<0.000000001,"independent intersection oracle")
	check(c.station_b_m-c.station_a_m>20.0 and not c.grade_separated and c.height_status=="unknown","distinct source stations")
	var reflected: Array=[]
	for p in bow:
		reflected.append(Vector2(-p.x,p.y))
	var mirrored: Dictionary=T.audit_chords(reflected)
	check(mirrored.crossings.size()==1 and absf(mirrored.crossings[0].x_m+c.x_m)<0.000000001 and mirrored.crossings[0].edge_b==c.edge_b,"reflection")
	var endpoint: Array=[Vector2(0,0),Vector2(10,0),Vector2(5,0),Vector2(5,10)]
	check(not T.audit_chords(endpoint).ambiguous.is_empty(),"nonadjacent endpoint contact unresolved")
	var collinear: Array=[Vector2(0,0),Vector2(10,0),Vector2(8,0),Vector2(2,0)]
	check(not T.audit_chords(collinear).ambiguous.is_empty(),"overlapping collinear chords unresolved")
	check(T.audit_chords([Vector2.ZERO,Vector2.ZERO,Vector2(1,1),Vector2(2,2)]).status=="invalid","collapsed chord veto")
	check(T.audit_chords([Vector2.ZERO,Vector2(INF,0),Vector2(1,1),Vector2(2,2)]).status=="invalid","nonfinite coordinate veto")
	var frozen: PackedByteArray=var_to_bytes(bow)
	check(T.audit_chords(bow)==b and var_to_bytes(bow)==frozen,"deterministic immutable")
	check(not b.elevation_verified and not b.motion_authorized and not b.sporting_ready,"planar inventory never authorizes motion")
	var low: Dictionary=occupied(0.0,2.0)
	var high: Dictionary=occupied(4.0,6.0)
	var sep: Dictionary=T.vertical_hypothesis(low,high)
	check(sep.separated and absf(sep.margin_m-1.5)<0.000000001 and not sep.elevation_verified and not sep.sporting_ready and not sep.motion_authorized,"synthetic separated intervals")
	check(T.vertical_hypothesis(high,low)==sep,"vertical symmetry")
	check(not T.vertical_hypothesis(low,occupied(2.5,4.5)).separated,"reserve equality veto")
	check(not T.vertical_hypothesis(low,occupied(1.0,3.0)).separated,"vertical overlap veto")
	check(T.vertical_hypothesis(low,{}).status=="unresolved","missing altitude veto")
	check(T.vertical_hypothesis(low,high,-1.0).status=="unresolved","negative reserve veto")
	check(T.vertical_hypothesis(low,occupied(6.0,4.0)).status=="unresolved","inverted bounds veto")
	var wrong: Dictionary=high.duplicate(true)
	wrong.kind="real_bridge"
	check(T.vertical_hypothesis(low,wrong).status=="unresolved","unsupported historical promotion veto")
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	check(not directory.is_empty() and manifest.tracks.size()==15,"pinned source coverage")
	var reports: Array=[]
	var total_pairs: int=0
	var total_crossings: int=0
	for row in manifest.tracks:
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),str(manifest.source)+"@"+str(manifest.commit))
		check(not src.is_empty(),"source imported "+str(row.code))
		if src.is_empty():
			continue
		var result: Dictionary=T.audit_chords(src.points_m)
		check(result.status=="inventoried" and result.edges==row.rows and result.pairs==int(row.rows)*(int(row.rows)-3)/2,"nonadjacent pair coverage "+str(row.code))
		check(result.ambiguous.is_empty() and result.crossings.size()==(1 if row.code=="JPN" else 0),"independent pinned CSV oracle "+str(row.code))
		if row.code=="JPN":
			var ok: bool=result.crossings.size()==1
			if ok:
				var p: Dictionary=result.crossings[0]
				ok=p.edge_a==509 and p.edge_b==984 and absf(float(p.u)-0.476931330255444)<0.000001 and absf(float(p.v)-0.9314301841890211)<0.000001 and p.station_b_m>p.station_a_m and p.height_status=="unknown" and not p.grade_separated
			check(ok,"Suzuka distinct branches and independently computed parameters")
		check(not result.elevation_verified and not result.sporting_ready and not result.motion_authorized,"no real elevation proof "+str(row.code))
		total_pairs+=int(result.pairs)
		total_crossings+=result.crossings.size()
		reports.append({"code":row.code,"audit":result})
	check(reports.size()==15 and total_crossings==1 and manifest.missing==["MON","EUR","SIN","KOR","IND"],"all pinned sources accounted")
	print("METRIC_CIRCUIT_TOPOLOGY_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"tracks":reports,"pairs":total_pairs,"crossings":total_crossings,"missing":manifest.missing,"elevation_verified":false,"sporting_ready":false,"motion_authorized":false}))
	if failures.is_empty(): print("METRIC_CIRCUIT_TOPOLOGY_PASS")
	quit(0 if failures.is_empty() else 1)
