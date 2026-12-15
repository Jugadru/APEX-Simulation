extends RefCounted
## Fixed-vs-refreshed longitudinal proxy only; no motion authority.
const COMMON: Array[float]=[0.4,1.0]
const SEAM_TOL: float=0.000001

static func point(arm: Dictionary,t: float) -> Dictionary:
	var v: float=float(arm.initial_speed_mps)
	var a: float=float(arm.initial_accel_mps2)
	var j: float=float(arm.jerk_proxy_mps3)
	return {"s":v*t+0.5*a*t*t+j*t*t*t/6.0,"v":v+a*t+0.5*j*t*t,"a":a+j*t}

static func _limits(arm: Dictionary,start: float,wet: float) -> bool:
	var end: float=start+1.0
	var a: float=float(arm.initial_accel_mps2)
	var j: float=float(arm.jerk_proxy_mps3)
	var p: Dictionary=point(arm,start)
	var q: Dictionary=point(arm,end)
	var lo: float=minf(p.v,q.v)
	var hi: float=maxf(p.v,q.v)
	if j!=0.0:
		var root: float=-a/j
		if root>start and root<end:
			var speed: float=point(arm,root).v
			lo=minf(lo,speed)
			hi=maxf(hi,speed)
	return lo>=0.0 and hi<=120.0 and minf(p.a,q.a)>=lerpf(-8.0,-4.0,wet) and maxf(p.a,q.a)<=lerpf(4.0,2.0,wet) and absf(j)<=lerpf(6.0,3.0,wet)

static func _screen(shifts: Array,forecasts: Array,missing: int) -> Dictionary:
	var lo: float=INF
	for p in forecasts:
		for i in range(2):
			var f: Dictionary=p.forecasts[i]
			var lower: float=minf(float(f.cv_gap_m)-float(f.cv_radius_m),float(f.ca_gap_m)-float(f.ca_radius_m))-float(shifts[i])
			lo=minf(lo,lower)
	var status: String="unknown"
	if lo<=8.0: status="veto"
	elif missing==0 and not forecasts.is_empty(): status="no_sampled_veto"
	return {"status":status,"min_sample_gap_m":lo if is_finite(lo) else null}

# Trusted 39R.5 arms and 39R.4 forecasts only; not an authorization boundary.
# Absolute fixed origin is retained, never silently reset to observed position.
static func compare(old: Dictionary,fresh: Dictionary,advance: float,elapsed: float,wet: float,forecasts: Array,missing: int) -> Dictionary:
	var out: Dictionary={"comparable":false,"reason":"unavailable_arm","motion_authorized":false,"sporting_ready":false}
	if old.get("within_proxy_limits")!=true or fresh.get("within_proxy_limits")!=true: return out
	if not is_finite(advance) or not is_finite(elapsed) or elapsed<=0.0 or elapsed>1.000001 or not is_finite(wet) or wet<0.0 or wet>1.0 or missing<0: return out
	var seam: Dictionary=point(old,elapsed)
	var measured: Dictionary=point(fresh,0.0)
	var errors: Dictionary={"position_m":float(seam.s)-advance,"speed_mps":float(seam.v)-float(measured.v),"accel_mps2":float(seam.a)-float(measured.a)}
	var compatible: bool=absf(errors.position_m)<=SEAM_TOL and absf(errors.speed_mps)<=SEAM_TOL and absf(errors.accel_mps2)<=SEAM_TOL
	var fixed_shifts: Array=[]
	var fresh_shifts: Array=[]
	var rows: Array=[]
	for h in COMMON:
		var fixed: Dictionary=point(old,elapsed+h)
		var updated: Dictionary=point(fresh,h)
		var relative_fixed: float=float(fixed.s)-advance
		fixed_shifts.append(relative_fixed-float(measured.v)*h)
		fresh_shifts.append(float(updated.s)-float(measured.v)*h)
		rows.append({"horizon_s":h,"fixed_distance_from_observed_m":relative_fixed,"fresh_distance_from_observed_m":updated.s,"fixed_speed_mps":fixed.v,"fresh_speed_mps":updated.v,"fixed_accel_mps2":fixed.a,"fresh_accel_mps2":updated.a})
	out.comparable=true
	out.reason="diagnostic_only"
	out["seam_error"]=errors
	out["splice_compatible"]=compatible
	out["fixed_within_latest_proxy_limits"]=_limits(old,elapsed,wet)
	out["fresh_within_latest_proxy_limits"]=_limits(fresh,0.0,wet)
	out["fixed_screen"]=_screen(fixed_shifts,forecasts,missing)
	out["fresh_screen"]=_screen(fresh_shifts,forecasts,missing)
	out["points"]=rows
	return out
