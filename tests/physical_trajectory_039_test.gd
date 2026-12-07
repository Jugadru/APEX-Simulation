extends SceneTree
const P=preload("res://scripts/experimental/race_physical_trajectory_039.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("PHYSICAL_TRAJECTORY_FAIL ",label)
func limits() -> Dictionary:
	return {"unit":"laboratory_si","provenance":"synthetic fixture only","min_speed_mps":1.0,"max_speed_mps":50.0,"max_accel_mps2":30.0,"max_yaw_rate_radps":1.5,"max_yaw_accel_radps2":4.0,"max_slip_rad":0.3}
func flat(v: float) -> Array:
	return [v,v,v,v]
func seg(lo: int,hi: int,x: Array,y: Array,yaw: Array) -> Dictionary:
	return {"start_ms":lo,"end_ms":hi,"curve":{"x":x,"y":y,"yaw_rad":yaw,"unit":"laboratory_m","provenance":"synthetic kinematic"}}
func car(id: String,segments: Array,length: float=5.0) -> Dictionary:
	return {"id":id,"body":F.laboratory_body(length,2.0,"synthetic"),"segments":segments,"limits":limits()}
func report(c: Dictionary,end_ms: int=1000,depth: int=14,budget: int=32767) -> Dictionary:
	return P.audit_car(c,0,end_ms,c.limits,depth,budget)
func _run() -> void:
	var straight: Dictionary=car("A",[seg(0,1000,[0.0,5.0,10.0,15.0],flat(0.0),flat(0.0))])
	var curved: Dictionary=car("B",[seg(0,1000,[0.0,5.0,10.0,15.0],[8.0,8.2,8.8,9.2],[0.04,0.05,0.08,0.08])],6.5)
	var frozen: PackedByteArray=var_to_bytes([straight,curved])
	check(bool(report(straight).certified),"straight 15m/s")
	check(bool(report(curved).certified),"curved forward aligned")
	check(report(curved)==report(curved),"deterministic")
	var joined: Dictionary=P.audit_roster([straight,curved],["A","B"],0,1000)
	check(bool(joined.certified) and joined.cars_completed==2 and joined.clearance.pairs_completed==1,"kinematics and clearance composed")
	check(P.audit_roster([curved,straight],["B","A"],0,1000)==joined,"order invariance")
	check(var_to_bytes([straight,curved])==frozen,"immutable inputs")
	check(not bool(joined.motion_authorized) and not bool(joined.sporting_ready),"never sporting authority")
	var wrong: Dictionary=curved.duplicate(true)
	wrong.segments[0].curve.yaw_rad=flat(PI*0.5)
	check(not bool(report(wrong).certified),"sideways vehicle veto")
	var mismatch: Dictionary=P.audit_roster([straight,wrong],["A","B"],0,1000)
	check(not bool(mismatch.certified) and bool(mismatch.clearance.certified) and mismatch.veto_id=="B","clearance alone insufficient")
	var reverse: Dictionary=straight.duplicate(true)
	reverse.segments[0].curve.x=[15.0,10.0,5.0,0.0]
	check(not bool(report(reverse).certified),"reverse travel rejected")
	var stopped: Dictionary=straight.duplicate(true)
	stopped.segments[0].curve.x=flat(0.0)
	check(not bool(report(stopped).certified),"undefined stopped heading rejected")
	var fast: Dictionary=straight.duplicate(true)
	fast.segments[0].curve.x=[0.0,20.0,40.0,60.0]
	check(not bool(report(fast).certified),"speed limit veto")
	var accel: Dictionary=straight.duplicate(true)
	accel.segments[0].curve.x=[0.0,1.0,4.0,22.0]
	check(not bool(report(accel).certified),"acceleration veto")
	var spin: Dictionary=straight.duplicate(true)
	spin.segments[0].curve.yaw_rad=[-1.0,-0.5,0.5,1.0]
	check(not bool(report(spin).certified),"yaw rate veto")
	var angular: Dictionary=straight.duplicate(true)
	angular.segments[0].curve.yaw_rad=[0.2,-0.2,-0.2,0.2]
	angular.limits.max_yaw_accel_radps2=1.0
	check(not bool(report(angular).certified),"yaw acceleration veto")
	var off_mid: Dictionary=straight.duplicate(true)
	off_mid.segments[0].curve.yaw_rad=[0.0,1.5,-1.5,0.0]
	off_mid.limits.max_yaw_rate_radps=100.0
	off_mid.limits.max_yaw_accel_radps2=100.0
	check(not bool(report(off_mid).certified),"off-midpoint slip excursion veto")
	check(str(report(off_mid,1000,0).reason)=="depth_limit","insufficient depth fails closed")
	check(str(report(off_mid,1000,14,1).reason)=="work_budget","budget fails closed")
	var seam: Dictionary=car("S",[straight.segments[0].duplicate(true),seg(1000,2000,[15.0,20.0,25.0,30.0],flat(0.0),flat(0.0))])
	check(bool(report(seam,2000).certified),"C2 straight seam")
	var jump: Dictionary=seam.duplicate(true)
	jump.segments[1].curve.x=[15.0,21.0,27.0,33.0]
	check(str(report(jump,2000).reason)=="derivative_seam","velocity seam veto")
	jump=seam.duplicate(true)
	jump.segments[1].curve.x=[15.0,20.0,26.0,32.0]
	check(str(report(jump,2000).reason)=="derivative_seam","acceleration seam veto")
	jump=seam.duplicate(true)
	jump.segments[1].curve.yaw_rad=[0.0,0.05,0.1,0.15]
	check(str(report(jump,2000).reason)=="derivative_seam","yaw-rate seam veto")
	var invalid: Dictionary=straight.duplicate(true)
	invalid.limits.unit="presentation_world_unit"
	check(str(report(invalid).status)=="invalid","invalid physical units")
	invalid=straight.duplicate(true)
	invalid.limits.max_slip_rad=INF
	check(str(report(invalid).status)=="invalid","nonfinite limit rejected")
	invalid=curved.duplicate(true)
	invalid.erase("limits")
	check(str(P.audit_roster([straight,invalid],["A","B"],0,1000).reason)=="missing_limits","missing per-car profile")
	var collide: Dictionary=curved.duplicate(true)
	collide.segments[0].curve.y=flat(0.0)
	check(str(P.audit_roster([straight,collide],["A","B"],0,1000).reason)=="clearance_gate","kinematics alone insufficient")
	check(str(P.audit_roster([straight,curved],["A","B"],0,1000,0.5,14,1).reason)=="work_budget","global kinematic budget")
	print("METRIC_PHYSICAL_TRAJECTORY_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"cars":joined.cars_completed,"pairs":joined.clearance.pairs_completed,"kinematic_intervals":joined.kinematic_intervals,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_PHYSICAL_TRAJECTORY_PASS")
	quit(0 if failures.is_empty() else 1)
