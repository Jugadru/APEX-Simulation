extends SceneTree
## Stage39 REV2 — fixed synthetic lab fixtures, no runtime sporting activation.
const C = preload("res://scripts/experimental/race_continuous_footprint_039.gd")
const F = preload("res://scripts/experimental/race_footprint_contract_039.gd")
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("CONTINUOUS_FOOTPRINT_FAIL ",label)
func pose(x: float,y: float,degrees: float=0.0) -> Dictionary:
	var a: float=deg_to_rad(degrees)
	return {"x":x,"y":y,"tx":cos(a),"ty":sin(a)}
func move(a: Dictionary,b: Dictionary) -> Dictionary:
	return {"start":a,"finish":b}
func _run() -> void:
	var small: Dictionary=F.laboratory_body(5.0,2.0,"synthetic reference body")
	var large: Dictionary=F.laboratory_body(6.5,2.5,"synthetic long body")
	var static_a: Dictionary=move(pose(0.0,0.0),pose(0.0,0.0))
	var static_b: Dictionary=move(pose(0.0,8.0),pose(0.0,8.0))
	var frozen: PackedByteArray=var_to_bytes([small,large,static_a,static_b])
	var far: Dictionary=C.certify(static_a,static_b,small,large)
	check(bool(far.certified) and far.minimum_margin_lower_m>0.0,"unequal stationary bodies certified")
	check(C.certify(static_a,static_b,small,large)==C.certify(static_b,static_a,large,small),"body swap symmetry")
	var crossing_a: Dictionary=move(pose(-8.0,0.0),pose(8.0,0.0))
	var crossing_b: Dictionary=move(pose(8.0,0.0),pose(-8.0,0.0))
	check(not bool(C.certify(crossing_a,crossing_b,small,large).certified),"crossing midinterval cannot pass")
	var angled: Dictionary=move(pose(0.0,0.0,-45.0),pose(0.0,0.0,45.0))
	var nearby: Dictionary=move(pose(0.0,3.0),pose(0.0,3.0))
	check(not bool(C.certify(angled,nearby,large,small).certified),"rotating longer body blocked")
	var along: Dictionary=move(pose(-4.0,0.0),pose(4.0,0.0))
	var parallel: Dictionary=move(pose(-4.0,4.0),pose(4.0,4.0))
	check(bool(C.certify(along,parallel,small,large).certified),"parallel unequal bodies separated for full interval")
	var rotation_a: Dictionary=move(pose(0.0,0.0,-30.0),pose(2.0,0.0,35.0))
	var rotation_b: Dictionary=move(pose(0.0,9.0,30.0),pose(2.0,9.0,-35.0))
	check(bool(C.certify(rotation_a,rotation_b,small,large).certified),"opposing turns certify full interval")
	check(not bool(C.certify(rotation_a,rotation_b,small,large,0.5,0).certified),"insufficient subdivision fails closed")
	var invalid_visual: Dictionary={"unit":"presentation_world_unit","length_m":5.0,"width_m":2.0,"provenance":"visual","sporting_ready":false}
	check(str(C.certify(static_a,static_b,invalid_visual,large).status)=="invalid","visual metres cannot be invented")
	check(str(C.certify(static_a,static_b,small,large,-1.0).status)=="invalid","negative reserved gap rejected")
	check(str(C.certify(static_a,static_b,small,large,0.5,21).status)=="invalid","invalid depth rejected")
	check(var_to_bytes([small,large,static_a,static_b])==frozen,"inputs never mutated")
	check(not bool(far.motion_authorized) and not bool(far.sporting_ready),"laboratory proof never authorizes sporting")
	print("METRIC_CONTINUOUS_FOOTPRINT_REPORT ",JSON.stringify({"checks":12,"failures":failures.size(),"stationary_intervals":far.intervals,"parallel_intervals":C.certify(along,parallel,small,large).intervals,"rotation_intervals":C.certify(rotation_a,rotation_b,small,large).intervals,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_CONTINUOUS_FOOTPRINT_PASS")
	quit(0 if failures.is_empty() else 1)
