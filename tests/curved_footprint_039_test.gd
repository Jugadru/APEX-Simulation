extends SceneTree
## Stage39 REV3 independent synthetic cubic-trajectory fixtures.
const Q = preload("res://scripts/experimental/race_curved_footprint_039.gd")
const F = preload("res://scripts/experimental/race_footprint_contract_039.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("CURVED_FOOTPRINT_FAIL ",label)
func curve(x: Array,y: Array,yaw: Array) -> Dictionary:
	return {"x":x,"y":y,"yaw_rad":yaw,"unit":"laboratory_m","provenance":"synthetic synchronized cubic"}
# Independent Bernstein evaluation, not the subdivision routine under test.
func value(v: Array,t: float) -> float:
	var u: float=1.0-t
	return u*u*u*float(v[0])+3.0*u*u*t*float(v[1])+3.0*u*t*t*float(v[2])+t*t*t*float(v[3])
func pose(p: Dictionary,t: float) -> Dictionary:
	var h: float=value(p.yaw_rad,t)
	return {"x":value(p.x,t),"y":value(p.y,t),"tx":cos(h),"ty":sin(h)}
func sampled(a: Dictionary,b: Dictionary,ba: Dictionary,bb: Dictionary) -> float:
	var minimum: float=INF
	for i in range(1001):
		var t: float=float(i)/1000.0
		minimum=minf(minimum,F.margin(pose(a,t),pose(b,t),ba,bb))
	return minimum
func reversed(c: Dictionary) -> Dictionary:
	var out: Dictionary=c.duplicate(true)
	for key in ["x","y","yaw_rad"]:
		out[key].reverse()
	return out
func _run() -> void:
	var small: Dictionary=F.laboratory_body(5.0,2.0,"reference synthetic")
	var large: Dictionary=F.laboratory_body(6.5,2.5,"long synthetic")
	var zero: Array=[0.0,0.0,0.0,0.0]
	var a: Dictionary=curve([0.0,4.0,8.0,12.0],[0.0,4.0,4.0,0.0],[0.2,0.4,-0.4,-0.2])
	var b: Dictionary=curve([0.0,4.0,9.0,12.0],[8.0,12.0,11.0,8.0],[0.1,0.3,-0.2,-0.1])
	var frozen: PackedByteArray=var_to_bytes([a,b,small,large])
	var safe: Dictionary=Q.certify(a,b,small,large)
	var sample_min: float=sampled(a,b,small,large)
	check(bool(safe.certified) and safe.minimum_margin_lower_m>0.0,"different curved trajectories certified")
	check(sample_min>0.0 and float(safe.minimum_margin_lower_m)<=sample_min+0.000001,"independent dense samples do not contradict bound")
	check(Q.certify(a,b,small,large)==safe,"deterministic")
	check(var_to_bytes([a,b,small,large])==frozen,"immutable input")
	check(bool(Q.certify(b,a,large,small).certified),"body swap")
	check(bool(Q.certify(reversed(a),reversed(b),small,large).certified),"time reversal")
	check(not bool(safe.motion_authorized) and not bool(safe.sporting_ready),"laboratory only")
	var still: Dictionary=curve(zero,zero,zero)
	var dipping: Dictionary=curve([0.0,6.0,-6.0,0.0],[8.0,0.0,0.0,8.0],zero)
	check(F.margin(pose(still,0.0),pose(dipping,0.0),small,large)>0.0 and F.margin(pose(still,1.0),pose(dipping,1.0),small,large)>0.0,"curve collision has clear endpoints")
	check(F.margin(pose(still,0.5),pose(dipping,0.5),small,large)<0.0,"curve collision has unsafe midpoint")
	check(not bool(Q.certify(still,dipping,small,large).certified),"curved intrusion veto")
	var off_mid: Dictionary=curve(zero,[8.0,-20.0,34.0,8.0],zero)
	check(F.margin(pose(still,0.5),pose(off_mid,0.5),small,large)>0.0 and F.margin(pose(still,0.25),pose(off_mid,0.25),small,large)<0.0,"off-midpoint fixture")
	check(not bool(Q.certify(still,off_mid,small,large).certified),"off-midpoint crossing veto")
	check(str(Q.certify(still,off_mid,small,large,0.5,0).reason)=="depth_limit","depth exhaustion fails closed")
	check(str(Q.certify(still,off_mid,small,large,0.5,14,1).reason)=="interval_budget","budget exhaustion fails closed")
	var spin: Dictionary=curve(zero,zero,[0.0,TAU,TAU,0.0])
	var close: Dictionary=curve(zero,[3.5,3.5,3.5,3.5],zero)
	check(F.margin(pose(spin,0.0),pose(close,0.0),large,small)>0.0,"explicit yaw endpoint clear")
	check(not bool(Q.certify(spin,close,large,small).certified),"explicit yaw excursion veto")
	var boundary: Dictionary=curve(zero,[2.75,2.75,2.75,2.75],zero)
	check(not bool(Q.certify(still,boundary,small,large).certified),"reserved boundary fails closed")
	var bad: Dictionary=a.duplicate(true)
	bad.unit="presentation_world_unit"
	check(str(Q.certify(bad,b,small,large).status)=="invalid","visual path unit rejected")
	bad=a.duplicate(true)
	bad.x=[0.0,INF,1.0,2.0]
	check(str(Q.certify(bad,b,small,large).status)=="invalid","nonfinite controls rejected")
	bad=a.duplicate(true)
	bad.yaw_rad=[0.0,0.0,0.0]
	check(str(Q.certify(bad,b,small,large).status)=="invalid","malformed control count rejected")
	check(str(Q.certify(a,b,small,large,-0.1).status)=="invalid","negative gap rejected")
	check(str(Q.certify(a,b,small,large,0.5,14,0).status)=="invalid","invalid budget rejected")
	var visual: Dictionary={"unit":"presentation_world_unit","length_m":5.0,"width_m":2.0,"provenance":"visual","sporting_ready":false}
	check(str(Q.certify(a,b,visual,large).status)=="invalid","visual body rejected")
	print("METRIC_CURVED_FOOTPRINT_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"safe_intervals":safe.intervals,"independent_samples":1001,"sampled_minimum_m":sample_min,"minimum_margin_lower_m":safe.minimum_margin_lower_m,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_CURVED_FOOTPRINT_PASS")
	quit(0 if failures.is_empty() else 1)
