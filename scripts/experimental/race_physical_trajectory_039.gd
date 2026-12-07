extends RefCounted
## Stage39 REV5: forward-motion laboratory kinematic admissibility.
## Explicit synthetic limits only; no tyre, force, grip or runtime authority.
const T=preload("res://scripts/experimental/race_timed_footprint_039.gd")
const C=preload("res://scripts/experimental/race_continuous_footprint_039.gd")
const MAX_WORK: int=32767
const SEAM_TOL: float=0.000001
const KEYS: Array=["min_speed_mps","max_speed_mps","max_accel_mps2","max_yaw_rate_radps","max_yaw_accel_radps2","max_slip_rad"]

static func _valid_limits(l: Dictionary) -> bool:
	if l.get("unit","")!="laboratory_si" or str(l.get("provenance","")).strip_edges().is_empty():
		return false
	for k in KEYS:
		var v: Variant=l.get(k,null)
		if not (v is int or v is float) or not is_finite(float(v)) or float(v)<=0.0 or float(v)>10000.0:
			return false
	return float(l.min_speed_mps)<float(l.max_speed_mps) and float(l.max_slip_rad)<PI*0.5

static func _norm(x: float,y: float) -> float:
	return sqrt(x*x+y*y)

static func _derivative(v: Array,seconds: float) -> Array:
	var out: Array=[]
	for i in range(v.size()-1):
		out.append(float(v.size()-1)*(float(v[i+1])-float(v[i]))/seconds)
	return out

static func _controls(s: Dictionary) -> Array:
	var dt: float=float(int(s.end_ms)-int(s.start_ms))/1000.0
	var vx: Array=_derivative(s.curve.x,dt)
	var vy: Array=_derivative(s.curve.y,dt)
	var yaw: Array=s.curve.yaw_rad.duplicate()
	var omega: Array=_derivative(yaw,dt)
	return [vx,vy,_derivative(vx,dt),_derivative(vy,dt),yaw,omega,_derivative(omega,dt)]

# De Casteljau subdivision of polynomials of degree one, two or three.
# Subdivide physical derivative polynomials directly, not short-interval
# positions whose finite differences may lose significant digits.
static func _split(v: Array) -> Array:
	var layer: Array=v.duplicate()
	var left: Array=[float(layer[0])]
	var right: Array=[float(layer.back())]
	while layer.size()>1:
		var next: Array=[]
		for i in range(layer.size()-1):
			next.append(0.5*(float(layer[i])+float(layer[i+1])))
		layer=next
		left.append(float(layer[0]))
		right.push_front(float(layer.back()))
	return [left,right]

static func _result(status: String,reason: String,work: int,segment: int,window: Array) -> Dictionary:
	return {"status":status,"reason":reason,"certified":status=="admissible","intervals":work,"segment_index":segment,"window_ms":window,"motion_authorized":false,"sporting_ready":false,"unit":"laboratory_si"}

# Convex hulls bound continuous speed, acceleration, yaw derivatives.
# The velocity hull sits inside a disk centered on its midpoint velocity.
# If disk radius < speed, its directional cone has half-angle asin(r/v).
# Add yaw deviation from its own midpoint to bound body/velocity angle.
# Positive results are sufficient, not necessary; numeric guards are not
# directed-rounding arithmetic. Strict limits require nonzero headroom.
static func audit_car(car: Dictionary,start_ms: int,end_ms: int,limits: Dictionary,max_depth: int=14,budget: int=MAX_WORK) -> Dictionary:
	var invalid: Dictionary=_result("invalid","input_contract",0,-1,[])
	if start_ms<0 or end_ms>T.MAX_TIME_MS or end_ms<=start_ms or not T._valid_car(car,start_ms,end_ms) or not _valid_limits(limits):
		return invalid
	if max_depth<0 or max_depth>C.MAX_DEPTH or budget<1 or budget>MAX_WORK:
		return invalid
	var previous: Array=[]
	var work: int=0
	for si in range(car.segments.size()):
		var s: Dictionary=car.segments[si]
		var root: Array=_controls(s)
		var scale: float=1.0
		for poly in root:
			for v in poly:
				if not is_finite(float(v)):
					return invalid
				scale=maxf(scale,absf(float(v)))
		# Input coordinate magnitude and shortest admitted duration affect
		# derivative subtraction error; include them in the engineering guard.
		var dt: float=float(int(s.end_ms)-int(s.start_ms))/1000.0
		var input_scale: float=1.0
		for key in ["x","y","yaw_rad"]:
			for v in s.curve[key]:
				input_scale=maxf(input_scale,absf(float(v)))
		var guard: float=0.0000000001+0.000000000001*(scale+input_scale*(1.0+1.0/dt+1.0/(dt*dt)))
		if not previous.is_empty():
			for k in [0,1,2,3,5,6]:
				if absf(float(previous[k].back())-float(root[k][0]))>SEAM_TOL:
					return _result("uncertified","derivative_seam",work,si,[s.start_ms,s.start_ms])
		previous=root
		var stack: Array=[[root,0,0.0,1.0]]
		while not stack.is_empty():
			if work>=budget:
				return _result("uncertified","work_budget",work,si,[s.start_ms,s.end_ms])
			var item: Array=stack.pop_back()
			var p: Array=item[0]
			var halves: Array=[]
			var mid: Array=[]
			for poly in p:
				var pair: Array=_split(poly)
				halves.append(pair)
				mid.append(float(pair[0].back()))
			work+=1
			var lo: float=lerpf(float(s.start_ms),float(s.end_ms),float(item[2]))
			var hi: float=lerpf(float(s.start_ms),float(s.end_ms),float(item[3]))
			var v: float=_norm(mid[0],mid[1])
			var acc: float=_norm(mid[2],mid[3])
			var slip: float=absf(atan2(sin(float(mid[4])-atan2(mid[1],mid[0])),cos(float(mid[4])-atan2(mid[1],mid[0]))))
			if v<=float(limits.min_speed_mps) or v>=float(limits.max_speed_mps) or acc>=float(limits.max_accel_mps2) or absf(mid[5])>=float(limits.max_yaw_rate_radps) or absf(mid[6])>=float(limits.max_yaw_accel_radps2) or slip>=float(limits.max_slip_rad):
				return _result("uncertified","sampled_kinematic_veto",work,si,[lo,hi])
			var vr: float=0.0
			var vmax: float=0.0
			var amax: float=0.0
			var yawdev: float=0.0
			var omegamax: float=0.0
			var alphamax: float=0.0
			for i in range(p[0].size()):
				vr=maxf(vr,_norm(float(p[0][i])-float(mid[0]),float(p[1][i])-float(mid[1])))
				vmax=maxf(vmax,_norm(p[0][i],p[1][i]))
			for i in range(p[2].size()):
				amax=maxf(amax,_norm(p[2][i],p[3][i]))
			for y in p[4]:
				yawdev=maxf(yawdev,absf(float(y)-float(mid[4])))
			for omega in p[5]:
				omegamax=maxf(omegamax,absf(float(omega)))
			for alpha in p[6]:
				alphamax=maxf(alphamax,absf(float(alpha)))
			var vlow: float=v-vr-4.0*guard
			var safe: bool=vlow>float(limits.min_speed_mps) and vmax+4.0*guard<float(limits.max_speed_mps) and amax+4.0*guard<float(limits.max_accel_mps2) and omegamax+4.0*guard<float(limits.max_yaw_rate_radps) and alphamax+4.0*guard<float(limits.max_yaw_accel_radps2)
			if safe:
				var cone: float=asin(clampf((vr+4.0*guard)/(v-2.0*guard),0.0,1.0))
				if slip+yawdev+cone+4.0*guard<float(limits.max_slip_rad):
					continue
			var depth: int=int(item[1])
			if depth>=max_depth:
				return _result("uncertified","depth_limit",work,si,[lo,hi])
			var left: Array=[]
			var right: Array=[]
			for pair in halves:
				left.append(pair[0])
				right.append(pair[1])
			var tm: float=0.5*(float(item[2])+float(item[3]))
			stack.append([right,depth+1,tm,item[3]])
			stack.append([left,depth+1,item[2],tm])
	return _result("admissible","continuous_kinematic_bounds",work,-1,[])

# Composed gate: REV4 clearance AND every declared car's kinematic proof.
# Per-car limits must be explicitly supplied; they are not sporting values.
static func audit_roster(roster: Array,ids: Array,start_ms: int,end_ms: int,gap_m: float=0.5,max_depth: int=14,kinematic_budget: int=MAX_WORK) -> Dictionary:
	var clearance: Dictionary=T.audit(roster,ids,start_ms,end_ms,gap_m,max_depth)
	var out: Dictionary={"status":"uncertified","certified":false,"clearance":clearance,"cars_completed":0,"kinematic_intervals":0,"veto_id":"","reason":"clearance_gate","motion_authorized":false,"sporting_ready":false}
	if not bool(clearance.certified):
		return out
	if kinematic_budget<1 or kinematic_budget>MAX_WORK:
		out.reason="invalid_kinematic_budget"
		return out
	var sorted_ids: Array=ids.duplicate()
	sorted_ids.sort()
	for id in sorted_ids:
		for car in roster:
			if car.id!=id:
				continue
			out.veto_id=id
			if not car.get("limits",null) is Dictionary:
				out.reason="missing_limits"
				return out
			var remaining: int=kinematic_budget-int(out.kinematic_intervals)
			if remaining<1:
				out.reason="work_budget"
				return out
			var report: Dictionary=audit_car(car,start_ms,end_ms,car.limits,max_depth,remaining)
			out.kinematic_intervals+=int(report.intervals)
			if not bool(report.certified):
				out.reason=report.reason
				out["kinematic_veto"]=report
				return out
			out.cars_completed+=1
	out.status="admissible"
	out.certified=true
	out.reason="all_declared_cars_and_pairs"
	out.veto_id=""
	return out
