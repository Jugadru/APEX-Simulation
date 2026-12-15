extends RefCounted
## 39R.5: polynomial longitudinal progress candidates, NOT metric trajectories.
## Limits are explicit laboratory hypotheses in progress-equivalent SI units.
const HORIZONS: Array[float]=[0.4,1.0,2.0]
const DURATION: float=2.0
const REFERENCE_GAP: float=8.0

static func _num(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))

static func limits(wet: float) -> Dictionary:
	if not is_finite(wet) or wet<0.0 or wet>1.0: return {}
	return {"min_a":lerpf(-8.0,-4.0,wet),"max_a":lerpf(4.0,2.0,wet),"max_jerk":lerpf(6.0,3.0,wet),"brake_target":lerpf(-4.0,-2.0,wet),"gain_target":lerpf(2.0,1.0,wet),"max_speed":120.0}

static func point(v: float,a: float,j: float,t: float) -> Dictionary:
	return {"time_s":t,"progress_distance_m":v*t+0.5*a*t*t+j*t*t*t/6.0,"speed_proxy_mps":v+a*t+0.5*j*t*t,"accel_proxy_mps2":a+j*t}

static func candidate(v: float,a: float,target: float,wet: float) -> Dictionary:
	var out: Dictionary={"within_proxy_limits":false,"reason":"invalid_input","points":[],"motion_authorized":false,"sporting_ready":false}
	var lim: Dictionary=limits(wet)
	if lim.is_empty() or not is_finite(v) or not is_finite(a) or not is_finite(target): return out
	if v<0.0 or v>float(lim.max_speed) or a<float(lim.min_a) or a>float(lim.max_a) or target<float(lim.min_a) or target>float(lim.max_a):
		out.reason="acceleration_or_speed_limit"
		return out
	var j: float=(target-a)/DURATION
	if absf(j)>float(lim.max_jerk):
		out.reason="jerk_limit"
		return out
	var last: Dictionary=point(v,a,j,DURATION)
	var lo: float=minf(v,float(last.speed_proxy_mps))
	var hi: float=maxf(v,float(last.speed_proxy_mps))
	# Speed is quadratic. Check the interior extremum, not only samples.
	if j!=0.0:
		var root: float=-a/j
		if root>0.0 and root<DURATION:
			var extremum: float=point(v,a,j,root).speed_proxy_mps
			lo=minf(lo,extremum)
			hi=maxf(hi,extremum)
	if lo<0.0 or hi>float(lim.max_speed):
		out.reason="continuous_speed_limit"
		return out
	out.within_proxy_limits=true
	out.reason="analytic_proxy_bounds"
	out["jerk_proxy_mps3"]=j
	out["speed_min_mps"]=lo
	out["speed_max_mps"]=hi
	out["initial_speed_mps"]=v
	out["initial_accel_mps2"]=a
	out["target_accel_mps2"]=target
	out.points.append(point(v,a,j,0.0))
	for t in HORIZONS: out.points.append(point(v,a,j,t))
	return out

# A screening diagnostic only: forecasts are relative to observed motion,
# not independent opponent trajectories. CV shift and CA stress envelope
# are hypothetical counterfactuals; no continuous or geometric clearance.
static func screen(arm: Dictionary,forecasts: Array,missing: int) -> Dictionary:
	var out: Dictionary={"status":"unknown","reason":"missing_forecast","checked_pairs":0,"min_sample_gap_m":null,"motion_authorized":false,"sporting_ready":false}
	if arm.get("within_proxy_limits")!=true:
		out.reason="proxy_kinematic_veto"
		out.status="veto"
		return out
	if missing<0 or forecasts.size()>39 or missing+forecasts.size()>39: return out
	var lo: float=INF
	for prediction in forecasts:
		if not prediction is Dictionary or prediction.get("valid")!=true or not prediction.get("forecasts") is Array or prediction.forecasts.size()!=3: return out
		for i in range(3):
			var f: Variant=prediction.forecasts[i]
			if not f is Dictionary: return out
			for key in ["horizon_s","cv_gap_m","ca_gap_m","cv_radius_m","ca_radius_m"]:
				if not _num(f.get(key)): return out
			if absf(float(f.horizon_s)-HORIZONS[i])>0.000001 or float(f.cv_radius_m)<0.0 or float(f.ca_radius_m)<0.0: return out
			var delta: float=float(arm.points[i+1].progress_distance_m)-float(arm.initial_speed_mps)*HORIZONS[i]
			var lower: float=minf(float(f.cv_gap_m)-float(f.cv_radius_m),float(f.ca_gap_m)-float(f.ca_radius_m))-delta
			lo=minf(lo,lower)
		out.checked_pairs+=1
	if is_finite(lo): out.min_sample_gap_m=lo
	if lo<=REFERENCE_GAP:
		out.status="veto"
		out.reason="sampled_uncertainty_gap"
	elif missing>0:
		out.reason="missing_forecast"
	elif forecasts.is_empty():
		out.reason="no_observed_forward_pair"
	else:
		out.status="no_sampled_veto"
		out.reason="heuristic_only"
	return out
