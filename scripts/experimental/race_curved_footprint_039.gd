extends RefCounted
## Stage39 REV3: continuous cubic centre paths and explicit unwrapped yaw.
## Laboratory only. No track registration, steering or sporting authorization.
const F = preload("res://scripts/experimental/race_footprint_contract_039.gd")
const C = preload("res://scripts/experimental/race_continuous_footprint_039.gd")
const MAX_INTERVALS: int = 32767
const MAX_YAW_RAD: float = 32.0*TAU

static func _valid_curve(curve: Dictionary) -> bool:
	if curve.get("unit","")!="laboratory_m" or str(curve.get("provenance","")).strip_edges().is_empty():
		return false
	for key in ["x","y","yaw_rad"]:
		var v: Variant=curve.get(key,null)
		if not v is Array or v.size()!=4:
			return false
		var limit: float=MAX_YAW_RAD if key=="yaw_rad" else C.MAX_LAB_MAGNITUDE_M
		for p in v:
			if not (p is float or p is int) or not is_finite(float(p)) or absf(float(p))>limit:
				return false
	return true

# Exact cubic subdivision in real arithmetic. Each child preserves the
# original parameterized path on its half of the parent time interval.
static func _split(v: Array) -> Array:
	var a: float=0.5*(float(v[0])+float(v[1]))
	var b: float=0.5*(float(v[1])+float(v[2]))
	var c: float=0.5*(float(v[2])+float(v[3]))
	var d: float=0.5*(a+b)
	var e: float=0.5*(b+c)
	var m: float=0.5*(d+e)
	return [[float(v[0]),a,d,m],[m,e,c,float(v[3])]]

static func _radius(body: Dictionary) -> float:
	return 0.5*sqrt(float(body.length_m)*float(body.length_m)+float(body.width_m)*float(body.width_m))

static func _result(status: String, reason: String, intervals: int, lower: float, witness: float) -> Dictionary:
	return {"status":status,"reason":reason,"certified":status=="separated","intervals":intervals,"minimum_margin_lower_m":lower,"sampled_witness_margin_m":witness,"motion_authorized":false,"sporting_ready":false,"unit":"laboratory_m"}

# For each child, relative centre and both yaw polynomials lie inside
# their Bezier control hulls. The SAT axis chosen at the midpoint is fixed
# for the entire child interval. Bound relative centre displacement by
# the farthest relative control point and each support displacement by
# circumradius times the largest yaw control deviation. This suffices in
# exact arithmetic; float64 guard is conservative engineering practice,
# not directed-rounding interval arithmetic. No tangent or tyre model.
static func certify(a: Dictionary,b: Dictionary,body_a: Dictionary,body_b: Dictionary,gap_m: float=0.5,max_depth: int=14,interval_budget: int=MAX_INTERVALS) -> Dictionary:
	var invalid: Dictionary=_result("invalid","input_contract",0,-INF,INF)
	if not _valid_curve(a) or not _valid_curve(b) or not F._valid_body(body_a) or not F._valid_body(body_b):
		return invalid
	if not is_finite(gap_m) or gap_m<0.0 or gap_m>C.MAX_LAB_MAGNITUDE_M or max_depth<0 or max_depth>C.MAX_DEPTH or interval_budget<1 or interval_budget>MAX_INTERVALS:
		return invalid
	for body in [body_a,body_b]:
		if float(body.length_m)>C.MAX_LAB_MAGNITUDE_M or float(body.width_m)>C.MAX_LAB_MAGNITUDE_M:
			return invalid
	var ra: float=_radius(body_a)
	var rb: float=_radius(body_b)
	var dx: Array=[]
	var dy: Array=[]
	for i in range(4):
		dx.append(float(b.x[i])-float(a.x[i]))
		dy.append(float(b.y[i])-float(a.y[i]))
	var scale: float=1.0+ra+rb+gap_m
	for i in range(4):
		scale+=absf(float(a.x[i]))+absf(float(a.y[i]))+absf(float(b.x[i]))+absf(float(b.y[i]))+absf(float(dx[i]))+absf(float(dy[i]))+ra*absf(float(a.yaw_rad[i]))+rb*absf(float(b.yaw_rad[i]))
	# Fixed root-dependent guard covers subdivision depth and scale.
	var guard: float=0.0000001+0.000000000001*scale
	var stack: Array=[[dx,dy,a.yaw_rad.duplicate(),b.yaw_rad.duplicate(),0]]
	var checked: int=0
	var minimum_lower: float=INF
	var witness: float=INF
	while not stack.is_empty():
		if checked>=interval_budget:
			return _result("uncertified","interval_budget",checked,-INF,witness)
		var item: Array=stack.pop_back()
		var sx: Array=_split(item[0])
		var sy: Array=_split(item[1])
		var sa: Array=_split(item[2])
		var sb: Array=_split(item[3])
		var mx: float=float(sx[0][3])
		var my: float=float(sy[0][3])
		var ma: float=float(sa[0][3])
		var mb: float=float(sb[0][3])
		var pa: Dictionary={"x":0.0,"y":0.0,"tx":cos(ma),"ty":sin(ma)}
		var pb: Dictionary={"x":mx,"y":my,"tx":cos(mb),"ty":sin(mb)}
		var margin: float=F.margin(pa,pb,body_a,body_b,gap_m)
		checked+=1
		if not is_finite(margin):
			return invalid
		witness=minf(witness,margin)
		if margin<=C.CLEARANCE_EPS_M:
			return _result("uncertified","sampled_margin_veto",checked,-INF,witness)
		var centre: float=0.0
		var yaw_a: float=0.0
		var yaw_b: float=0.0
		for i in range(4):
			var ex: float=float(item[0][i])-mx
			var ey: float=float(item[1][i])-my
			centre=maxf(centre,sqrt(ex*ex+ey*ey))
			yaw_a=maxf(yaw_a,absf(float(item[2][i])-ma))
			yaw_b=maxf(yaw_b,absf(float(item[3][i])-mb))
		var lower: float=margin-centre-ra*yaw_a-rb*yaw_b-guard
		if lower>C.CLEARANCE_EPS_M:
			minimum_lower=minf(minimum_lower,lower)
			continue
		var depth: int=int(item[4])
		if depth>=max_depth:
			return _result("uncertified","depth_limit",checked,-INF,witness)
		stack.append([sx[1],sy[1],sa[1],sb[1],depth+1])
		stack.append([sx[0],sy[0],sa[0],sb[0],depth+1])
	return _result("separated","control_hull_bound",checked,minimum_lower,witness)
