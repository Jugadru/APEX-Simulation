extends RefCounted
## Stage39 REV2.1 — conservative continuous unequal-body separation research.
## LABORATORY METRES ONLY. Never authorizes sporting motion or asset scaling.
const Footprint = preload("res://scripts/experimental/race_footprint_contract_039.gd")
const MAX_DEPTH: int = 20
const CLEARANCE_EPS_M: float = 0.000001
const MAX_LAB_MAGNITUDE_M: float = 1000000.0

static func _valid_pose(p: Dictionary) -> bool:
	for k in ["x","y","tx","ty"]:
		if not p.has(k) or not (p[k] is float or p[k] is int) or not is_finite(float(p[k])):
			return false
	return absf(float(p.x))<=MAX_LAB_MAGNITUDE_M and absf(float(p.y))<=MAX_LAB_MAGNITUDE_M and absf(float(p.tx)*float(p.tx)+float(p.ty)*float(p.ty)-1.0) <= 0.000001

static func _valid_motion(m: Dictionary) -> bool:
	if not m.has_all(["start","finish"]):
		return false
	if not (m.start is Dictionary) or not (m.finish is Dictionary):
		return false
	if not _valid_pose(m.start) or not _valid_pose(m.finish):
		return false
	# An exact half-turn has ambiguous interpolation direction.
	return absf(absf(_delta_heading(m.start,m.finish))-PI)>0.000000001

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

# Affine centre translation and shortest-arc heading interpolation ONLY.
# Choose a separating SAT axis at the midpoint and KEEP IT FIXED in world
# coordinates throughout that interval. Relative translation and rotation
# of each body's support can reduce this gap by at most the speed bound
# times half the interval. This is NOT a Lipschitz bound on moving SAT axes.
# Scalar float64 and numerical guard are not formal interval arithmetic.
static func certify(a: Dictionary,b: Dictionary,body_a: Dictionary,body_b: Dictionary,gap_m: float=0.5,max_depth: int=14) -> Dictionary:
	var rejected: Dictionary={"status":"invalid","certified":false,"motion_authorized":false,"sporting_ready":false,"intervals":0}
	if not _valid_motion(a) or not _valid_motion(b):
		return rejected
	if not Footprint._valid_body(body_a) or not Footprint._valid_body(body_b):
		return rejected
	if not is_finite(gap_m) or gap_m<0.0 or gap_m>MAX_LAB_MAGNITUDE_M or max_depth<0 or max_depth>MAX_DEPTH:
		return rejected
	for body in [body_a,body_b]:
		if float(body.length_m)>MAX_LAB_MAGNITUDE_M or float(body.width_m)>MAX_LAB_MAGNITUDE_M:
			return rejected
	var dx0: float=float(b.start.x)-float(a.start.x)
	var dy0: float=float(b.start.y)-float(a.start.y)
	var dx1: float=float(b.finish.x)-float(a.finish.x)
	var dy1: float=float(b.finish.y)-float(a.finish.y)
	var dvx: float=dx1-dx0
	var dvy: float=dy1-dy0
	var radius_a: float=_body_radius(body_a)
	var radius_b: float=_body_radius(body_b)
	var lipschitz: float=sqrt(dvx*dvx+dvy*dvy)+absf(_delta_heading(a.start,a.finish))*radius_a+absf(_delta_heading(b.start,b.finish))*radius_b
	var numeric_guard: float=0.0000001+0.000000000001*(1.0+absf(dx0)+absf(dy0)+absf(dx1)+absf(dy1)+radius_a+radius_b+gap_m+lipschitz)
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
		var pa: Dictionary=_pose_at(a,mid)
		var pb: Dictionary=_pose_at(b,mid)
		pa.x=0.0
		pa.y=0.0
		pb.x=lerpf(dx0,dx1,mid)
		pb.y=lerpf(dy0,dy1,mid)
		var margin: float=Footprint.margin(pa,pb,body_a,body_b,gap_m)
		checked+=1
		if not is_finite(margin):
			return rejected
		witness=minf(witness,margin)
		var lower: float=margin-lipschitz*(hi-lo)*0.5-numeric_guard
		if lower>CLEARANCE_EPS_M:
			minimum_lower=minf(minimum_lower,lower)
			continue
		if depth>=max_depth:
			unresolved+=1
			continue
		stack.append([mid,hi,depth+1])
		stack.append([lo,mid,depth+1])
	var safe: bool=unresolved==0
	return {"status":"separated" if safe else "uncertified","certified":safe,"motion_authorized":false,"sporting_ready":false,"intervals":checked,"unresolved":unresolved,"minimum_margin_lower_m":minimum_lower if safe else -INF,"sampled_witness_margin_m":witness,"laboratory_unit":"laboratory_m","bound_type":"fixed midpoint world-axis support bound","depth_limit":max_depth}
