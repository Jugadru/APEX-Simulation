extends RefCounted
## Stage39 REV2 — conservative continuous unequal-body separation research.
## LABORATORY METRES ONLY. Never authorizes sporting motion or asset scaling.
const Footprint = preload("res://scripts/experimental/race_footprint_contract_039.gd")
const MAX_DEPTH: int = 20
const CLEARANCE_EPS_M: float = 0.000001

static func _valid_pose(p: Dictionary) -> bool:
	for k in ["x","y","tx","ty"]:
		if not p.has(k) or not (p[k] is float or p[k] is int) or not is_finite(float(p[k])):
			return false
	return absf(float(p.tx)*float(p.tx)+float(p.ty)*float(p.ty)-1.0) <= 0.000001

static func _valid_motion(m: Dictionary) -> bool:
	if not m.has_all(["start","finish"]):
		return false
	if not (m.start is Dictionary) or not (m.finish is Dictionary):
		return false
	return _valid_pose(m.start) and _valid_pose(m.finish)

static func _delta_heading(start: Dictionary,finish: Dictionary) -> float:
	var cross: float=float(start.tx)*float(finish.ty)-float(start.ty)*float(finish.tx)
	var dot: float=float(start.tx)*float(finish.tx)+float(start.ty)*float(finish.ty)
	return atan2(cross,dot)

static func _pose_at(m: Dictionary,t: float) -> Dictionary:
	var a: Dictionary=m.start
	var b: Dictionary=m.finish
	var delta: float=_delta_heading(a,b)
	var angle: float=atan2(float(a.ty),float(a.tx))+delta*t
	return {"x":lerpf(float(a.x),float(b.x),t),"y":lerpf(float(a.y),float(b.y),t),"tx":cos(angle),"ty":sin(angle)}

static func _body_radius(body: Dictionary) -> float:
	return 0.5*sqrt(float(body.length_m)*float(body.length_m)+float(body.width_m)*float(body.width_m))

static func _motion_speed_bound(m: Dictionary,body: Dictionary) -> float:
	var a: Dictionary=m.start
	var b: Dictionary=m.finish
	var linear: float=Vector2(float(b.x)-float(a.x),float(b.y)-float(a.y)).length()
	return linear+absf(_delta_heading(a,b))*_body_radius(body)

# Max over four moving SAT axes is Lipschitz in normalized time with
# bound |vB-vA| + radiusA*|omegaA| + radiusB*|omegaB|.
# Thus margin(midpoint)-L*half_interval is a conservative lower bound.
# Coordinates and dimensions must belong to the same laboratory metre domain.
static func certify(a: Dictionary,b: Dictionary,body_a: Dictionary,body_b: Dictionary,gap_m: float=0.5,max_depth: int=14) -> Dictionary:
	var rejected: Dictionary={"status":"invalid","certified":false,"motion_authorized":false,"sporting_ready":false,"intervals":0}
	if not _valid_motion(a) or not _valid_motion(b):
		return rejected
	if not Footprint._valid_body(body_a) or not Footprint._valid_body(body_b):
		return rejected
	if not is_finite(gap_m) or gap_m<0.0 or max_depth<0 or max_depth>MAX_DEPTH:
		return rejected
	var va: Vector2=Vector2(float(a.finish.x)-float(a.start.x),float(a.finish.y)-float(a.start.y))
	var vb: Vector2=Vector2(float(b.finish.x)-float(b.start.x),float(b.finish.y)-float(b.start.y))
	var lipschitz: float=(vb-va).length()+absf(_delta_heading(a.start,a.finish))*_body_radius(body_a)+absf(_delta_heading(b.start,b.finish))*_body_radius(body_b)
	if not is_finite(lipschitz):
		return rejected
	var stack: Array=[[0.0,1.0,0]]
	var minimum_lower: float=INF
	var checked: int=0
	var unresolved: int=0
	var witness: float=INF
	while not stack.is_empty():
		var item: Array=stack.pop_back()
		var lo: float=float(item[0])
		var hi: float=float(item[1])
		var depth: int=int(item[2])
		var mid: float=(lo+hi)*0.5
		var margin: float=Footprint.margin(_pose_at(a,mid),_pose_at(b,mid),body_a,body_b,gap_m)
		checked+=1
		if not is_finite(margin):
			return rejected
		witness=minf(witness,margin)
		var lower: float=margin-lipschitz*(hi-lo)*0.5-0.0000001
		if lower>CLEARANCE_EPS_M:
			minimum_lower=minf(minimum_lower,lower)
			continue
		if depth>=max_depth:
			unresolved+=1
			continue
		stack.append([mid,hi,depth+1])
		stack.append([lo,mid,depth+1])
	var safe: bool=unresolved==0
	return {"status":"separated" if safe else "uncertified","certified":safe,"motion_authorized":false,"sporting_ready":false,"intervals":checked,"unresolved":unresolved,"minimum_margin_lower_m":minimum_lower if safe else -INF,"sampled_witness_margin_m":witness,"laboratory_unit":"laboratory_m","bound_type":"Lipschitz moving SAT","depth_limit":max_depth}
