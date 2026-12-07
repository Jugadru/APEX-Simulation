extends SceneTree
const S=preload("res://scripts/experimental/race_station_registration_039.gd")
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const G=preload("res://scripts/experimental/race_sporting_gate_039.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("STATION_REGISTRATION_FAIL ",label)
func near(a: float,b: float) -> bool:
	return is_finite(a) and is_finite(b) and absf(a-b)<0.000001
func _run() -> void:
	var anchors: Array=[[0.0,0.0],[0.25,40.0],[0.75,70.0],[1.0,100.0]]
	var f: Dictionary=S.build(100.0,80.0,1,anchors,"synthetic")
	var rev: Dictionary=S.build(100.0,80.0,-1,anchors,"synthetic")
	check(not f.is_empty() and not rev.is_empty(),"explicit maps")
	check(near(S.station(f,0.25),120.0) and near(S.station(rev,0.25),40.0),"both orientations")
	check(near(S.station(f,0.5),135.0) and near(S.station(rev,0.5),25.0),"nonuniform anchors")
	check(near(S.station(f,-0.25),50.0) and near(S.station(rev,-0.25),110.0),"negative lap")
	check(near(S.station(f,2.0),280.0) and near(S.station(rev,2.0),-120.0),"unwrapped lap")
	var roundtrip: bool=true
	for i in range(-1000,1001):
		var p: float=float(i)/137.0
		for reg in [f,rev]:
			roundtrip=roundtrip and near(S.progress_at(reg,S.station(reg,p)),p)
	check(roundtrip,"4002 inverse round trips")
	check(S.crossing_count(f,0.9,1.0)==1 and S.crossing_count(f,1.0,1.1)==0,"half-open seam")
	check(S.crossing_count(rev,-0.2,2.0)==3 and S.crossing_count(f,1.0,1.0)==0,"multi lap and zero interval")
	check(S.crossing_count(f,2.0,1.0)==-1,"reverse progress rejected")
	check(S.build(100.0,100.0,1,anchors,"synthetic").is_empty(),"origin domain")
	check(S.build(100.0,0.0,0,anchors,"synthetic").is_empty(),"direction domain")
	check(S.build(100.0,0.0,1,[[0,0],[0.5,70],[0.8,60],[1,100]],"synthetic").is_empty(),"nonmonotone distance rejected")
	check(S.build(100.0,0.0,1,[[0,0],[0.5,40],[0.5,60],[1,100]],"synthetic").is_empty(),"duplicate progress rejected")
	check(S.build(100.0,0.0,1,[[0,0],[1,99]],"synthetic").is_empty(),"incomplete lap rejected")
	check(S.build(100.0,0.0,1,anchors,"").is_empty(),"missing provenance rejected")
	check(S.build(100.0,0.0,1,[[0,0],[0.5,INF],[1,100]],"synthetic").is_empty(),"nonfinite anchor rejected")
	check(not is_finite(S.station(f,INF)) and not is_finite(S.station(f,10001.0)),"numeric bounds")
	var forged: Dictionary=f.duplicate(true)
	forged.timing_line_verified=true
	check(not is_finite(S.station(forged,0.0)),"no claimed verification")
	var edges: Dictionary=M.width_profile(100.0,[{"s":0.0,"left":4.0,"right":7.0},{"s":50.0,"left":4.0,"right":7.0}],"synthetic")
	# Reproduce a negative sub-ULP remainder using a nonconstant width
	# profile. Expected seam value comes from the first input knot, not
	# from another invocation of the implementation under test.
	var seam_lap: float=5000.0
	var seam_edges: Dictionary=M.width_profile(seam_lap,[{"s":0.0,"left":4.0,"right":7.0},{"s":2500.0,"left":8.0,"right":3.0}],"synthetic varying seam")
	check(M.periodic_station(-0.0000000000001,seam_lap)==0.0,"rounded upper endpoint canonicalized")
	check(M.periodic_station(seam_lap,seam_lap)==0.0 and M.periodic_station(-2.0*seam_lap,seam_lap)==0.0,"exact positive and negative cycles")
	check(M.periodic_station(-25.0,seam_lap)==4975.0,"ordinary negative remainder unchanged")
	check(M.periodic_station(seam_lap-0.000001,seam_lap)==seam_lap-0.000001 and M.periodic_station(0.000001,seam_lap)==0.000001,"interior coordinates not snapped")
	check(not is_finite(M.periodic_station(1.0,0.0)) and not is_finite(M.periodic_station(INF,seam_lap)) and not is_finite(M.periodic_station(1.0,INF)),"invalid periods and coordinates vetoed")
	check(M.edges_at(seam_edges,-0.0000000000001)==Vector2(4.0,7.0) and M.edges_at(seam_edges,seam_lap)==Vector2(4.0,7.0),"independent exact seam width")
	check(M.edges_at(seam_edges,1250.0)==Vector2(6.0,5.0) and M.edges_at(seam_edges,-1250.0)==Vector2(6.0,5.0),"nonconstant interior interpolation unchanged")
	var seam_loop: Dictionary=M.station_loop([Vector2(0.0,0.0),Vector2(1250.0,0.0),Vector2(1250.0,1250.0),Vector2(0.0,1250.0)])
	check(M.station_point(seam_loop,-0.0000000000001)==Vector2.ZERO and M.station_point(seam_loop,seam_lap)==Vector2.ZERO,"closed station point shares canonical origin")
	var source: Dictionary={"length_m":100.0,"edges":edges}
	check(S.oriented_widths(f,source,0.0)==Vector2(4.0,7.0) and S.oriented_widths(rev,source,0.0)==Vector2(7.0,4.0),"direction swaps asymmetric widths")
	check(not S.oriented_widths(f,{"length_m":99.0,"edges":edges},0.0).is_finite(),"wrong source lap veto")
	check(S.from_shape_fit(100.0,{"source_start_fraction":0.1,"reversed":"false"}).is_empty(),"typed fit direction")
	check(not f.timing_line_verified and not f.direction_verified and not f.motion_authorized and not f.sporting_ready,"flags closed")
	var original: PackedByteArray=var_to_bytes(anchors)
	S.station(f,0.4)
	check(var_to_bytes(anchors)==original and S.build(100.0,80.0,1,anchors,"synthetic")==f,"deterministic and immutable")
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	check(not directory.is_empty() and manifest.tracks.size()==15,"pinned references required")
	var tracks: Dictionary={}
	for track in season.tracks:
		tracks[track.code]=track
	var reports: Array=[]
	for row in manifest.tracks:
		var code: String=row.code
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),str(manifest.source)+"@"+str(manifest.commit))
		check(not src.is_empty(),"source imported "+code)
		if src.is_empty():
			continue
		var legacy: Dictionary=M.build_centerline(tracks[code])
		var fit: Dictionary=M.alignment(legacy.points_m,src.points_m,256)
		check(not fit.is_empty(),"shape fit available "+code)
		if fit.is_empty():
			continue
		var reg: Dictionary=S.from_shape_fit(float(src.length_m),fit.best)
		check(not reg.is_empty() and not reg.timing_line_verified and not reg.direction_verified,"hypothesis only "+code)
		if reg.is_empty():
			continue
		var max_error: float=0.0
		var max_inverse: float=0.0
		var width_ok: bool=true
		var canonical_ok: bool=true
		var legacy_endpoint_hits: int=0
		for i in range(-256,513):
			var p: float=float(i)/256.0
			var s: float=S.station(reg,p)
			max_error=maxf(max_error,absf(s-G.hypothetical_station(p,float(src.length_m),fit.best)))
			max_inverse=maxf(max_inverse,absf(S.progress_at(reg,s)-p))
			var legacy_wrapped: float=fposmod(s,float(src.length_m))
			if legacy_wrapped==float(src.length_m):
				legacy_endpoint_hits+=1
			var wrapped: float=M.periodic_station(s,float(src.length_m))
			canonical_ok=canonical_ok and is_finite(wrapped) and wrapped>=0.0 and wrapped<float(src.length_m)
			var raw_width: Vector2=M.edges_at(src.edges,s)
			var expected: Vector2=Vector2(raw_width.y,raw_width.x) if reg.direction==-1 else raw_width
			var actual: Vector2=S.oriented_widths(reg,src,p)
			width_ok=width_ok and raw_width.is_finite() and actual.is_finite() and actual.distance_to(expected)<0.000001
		check(max_error<0.000001 and max_inverse<0.000000001,"legacy fit consistency and inverse "+code)
		check(width_ok and S.crossing_count(reg,0.99,1.01)==1,"oriented widths and seam "+code)
		check(canonical_ok,"all 769 cyclic coordinates inside half-open interval "+code)
		var first: Dictionary=src.edges.knots[0]
		var seam_width: Vector2=Vector2(float(first.left),float(first.right))
		check(M.edges_at(src.edges,-0.0000000000001)==seam_width and M.edges_at(src.edges,float(src.length_m))==seam_width,"independent source seam width "+code)
		reports.append({"code":code,"origin_hypothesis_m":reg.origin_m,"direction_hypothesis":reg.direction,"max_station_error_m":max_error,"max_inverse_error":max_inverse,"samples":769,"legacy_endpoint_hits":legacy_endpoint_hits,"canonical_ok":canonical_ok,"timing_line_verified":false,"direction_verified":false,"sporting_ready":false})
	check(reports.size()==15 and manifest.missing==["MON","EUR","SIN","KOR","IND"],"all sources accounted without fabricated timing")
	print("METRIC_STATION_REGISTRATION_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"tracks":reports,"missing":manifest.missing,"timing_line_verified":false,"direction_verified":false,"sporting_ready":false,"motion_authorized":false}))
	if failures.is_empty(): print("METRIC_STATION_REGISTRATION_PASS")
	quit(0 if failures.is_empty() else 1)
