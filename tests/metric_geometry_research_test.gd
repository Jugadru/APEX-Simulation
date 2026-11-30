extends SceneTree
const M = preload("res://scripts/experimental/race_metric_geometry.gd")
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("METRIC_GEOMETRY_FAIL ",label)
func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var track: Dictionary={}
	for t in data.tracks:
		if str(t.code)=="JPN": track=t;break
	var profile: Dictionary=M.build(track,10.0,"official Suzuka range lower bound; NOT measured local width")
	check(not profile.is_empty(),"Suzuka metric profile")
	if profile.is_empty(): quit(1);return
	check(absf(float(profile.length_m)-5807.0)<0.001,"declared lap length in metres")
	var measured: float=0.0
	var pts: Array=profile.points_m
	for i in range(pts.size()): measured+=pts[i].distance_to(pts[(i+1)%pts.size()])
	check(absf(measured-5807.0)<0.02,"actual scaled centreline length")
	check(M.parallel_capacity(10.0,2.0,0.5,0.5)==3,"10m example fits three")
	check(M.parallel_capacity(12.0,2.0,0.5,0.5)==4,"12m example fits four")
	check(M.parallel_capacity(16.0,2.0,0.5,0.5)==6,"16m static packing example")
	check(M.parallel_capacity(1.0,2.0,0.5,0.5)==0,"insufficient width")
	check(M.parallel_capacity(12.0,0.0,0.5,0.5)==0,"invalid footprint")
	check(M.lane_bounds(6.0,4.0,2.0,0.5).is_equal_approx(Vector2(-2.5,4.5)),"asymmetric road boundaries")
	check(is_equal_approx(M.path_factor(0.0,2.0,0.0),1.0),"straight constant offset")
	check(is_equal_approx(M.path_factor(0.01,2.0,0.0),0.98),"inside arc shorter")
	check(is_equal_approx(M.path_factor(0.01,-2.0,0.0),1.02),"outside arc longer")
	check(M.path_factor(0.0,0.0,0.2)>1.0,"lane change has distance cost")
	check(is_inf(M.path_factor(0.5,2.0,0.0)),"singular offset rejected")
	var inside: float=M.curvature_speed_cap(M.constant_offset_curvature(0.01,2.0),20.0)
	var outside: float=M.curvature_speed_cap(M.constant_offset_curvature(0.01,-2.0),20.0)
	check(inside<outside,"shorter inside path has tighter curvature speed cap")
	check(M.curvature_speed_cap(INF,20.0)==0.0,"invalid curvature fails closed")
	print("METRIC_GEOMETRY_REPORT ",JSON.stringify({"track":"JPN","length_m":profile.length_m,"measured_polyline_m":measured,"scale":profile.scale,"quality":profile.geometry_quality,"capacity_10_12_16":[3,4,6],"inside_cap_mps":inside,"outside_cap_mps":outside}))
	if failures.is_empty(): print("METRIC_GEOMETRY_RESEARCH_PASS")
	quit(0 if failures.is_empty() else 1)
