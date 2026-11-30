extends SceneTree
const M = preload("res://scripts/experimental/race_metric_geometry.gd")
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("METRIC_GEOMETRY_FAIL ",label)

func sweep(s0: float, s1: float, d0: float, d1: float) -> Dictionary:
	return {"s0":s0,"s1":s1,"d0":d0,"d1":d1,"length":5.0,"width":2.0}
func corridor_fixture() -> void:
	# A synthetic 12m -> 8m narrowing with 10m asymmetric section; no
	# assertion that these widths occur at these locations on real Suzuka.
	var p: Dictionary=M.width_profile(1000.0,[{"s":0.0,"left":6.0,"right":6.0},{"s":100.0,"left":6.0,"right":6.0},{"s":120.0,"left":4.0,"right":4.0},{"s":200.0,"left":4.0,"right":4.0},{"s":300.0,"left":6.0,"right":4.0},{"s":900.0,"left":6.0,"right":6.0}],"synthetic laboratory")
	check(not p.is_empty(),"variable width profile valid")
	if p.is_empty(): return
	check(M.edges_at(p,110.0).is_equal_approx(Vector2(5.0,5.0)),"interpolated narrowing")
	check(M.edges_at(p,300.0).is_equal_approx(Vector2(6.0,4.0)),"asymmetric local width")
	check(M.edges_at(p,1000.0).is_equal_approx(M.edges_at(p,0.0)),"periodic width seam")
	check(M.width_profile(1000.0,[{"s":0.0,"left":6.0,"right":6.0},{"s":0.0,"left":4.0,"right":4.0}],"synthetic").is_empty(),"duplicate knot rejected")
	var four: Array=[]
	for lane in [-3.9,-1.3,1.3,3.9]: four.append(sweep(50.0,62.0,lane,lane))
	var frozen: PackedByteArray=var_to_bytes([p,four])
	var wide: Dictionary=M.validate_frame(p,four,0.5,0.5,0.5)
	check(bool(wide.safe),"four moving parallel cars on 12m laboratory section")
	check(var_to_bytes([p,four])==frozen,"frame validation does not mutate input")
	var narrow: Array=[]
	for lane in [-3.9,-1.3,1.3,3.9]: narrow.append(sweep(110.0,125.0,lane,lane))
	var pinch: Dictionary=M.validate_frame(p,narrow,0.5,0.5,0.5)
	check(not bool(pinch.safe) and pinch.edges==[0,3] and pinch.pairs.is_empty(),"narrowing vetoes outer footprints without invented merge")
	var three: Array=[sweep(50.0,62.0,-2.6,-2.6),sweep(50.0,62.0,0.0,0.0),sweep(50.0,62.0,2.6,2.6)]
	check(bool(M.validate_frame(p,three,0.5,0.5,0.5).safe),"three legal parallel corridors")
	var crossing: Array=[sweep(50.0,62.0,-2.6,2.6),sweep(50.0,62.0,0.0,0.0),sweep(50.0,62.0,2.6,-2.6)]
	var conflict: Dictionary=M.validate_frame(p,crossing,0.5,0.5,0.5)
	check(not bool(conflict.safe) and conflict.pairs.size()==3,"continuous sweep rejects all crossing pairs including nonadjacent")
	check(not M.swept_conflict(sweep(30.0,42.0,-2.6,2.6),sweep(50.0,62.0,2.6,-2.6),1000.0,0.5,0.5),"lateral crossover behind clear rival")
	check(M.swept_conflict(sweep(995.0,1007.0,0.0,0.0),sweep(1.0,5.0,0.0,0.0),1000.0,0.5,0.5),"collision through finish-line wrap")
	check(not M.swept_conflict(sweep(995.0,1007.0,-1.3,-1.3),sweep(1.0,5.0,1.3,1.3),1000.0,0.5,0.5),"separate corridors through finish-line wrap")
	check(M.swept_edges_clear(p,995.0,1007.0,3.9,3.9,5.0,2.0,0.5),"width footprint crosses finish seam")
	check(not M.swept_edges_clear(p,118.0,119.0,2.6,2.6,5.0,2.0,0.5),"front bumper enters narrow section before centre")
	check(M.swept_conflict(sweep(50.0,49.0,0.0,0.0),sweep(80.0,81.0,0.0,0.0),1000.0,0.5,0.5),"invalid reverse proposal fails closed")
	print("METRIC_CORRIDOR_REPORT ",JSON.stringify({"quality":"synthetic laboratory","four_parallel":wide,"narrowing":pinch,"three_crossing":conflict}))

func run() -> void:
	corridor_fixture()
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
