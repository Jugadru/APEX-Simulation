extends RefCounted
## Isolated longitudinal kinematic plant. Never connected to RaceEngine.
const Longitudinal=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const Compare=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
const GAIN: float=0.5

static func _valid_state(state: Dictionary) -> bool:
	for k in ["s","v","a"]:
		if not Longitudinal._num(state.get(k)): return false
	return float(state.v)>=0.0 and float(state.v)<=120.0

# Controller observes s/v/a, current reference and current limits only.
static func plan(state: Dictionary,reference_v: float,wet: float) -> Dictionary:
	if not _valid_state(state) or not is_finite(reference_v) or reference_v<0.0 or reference_v>120.0: return {"within_proxy_limits":false,"reason":"invalid_state_or_reference"}
	var lim: Dictionary=Longitudinal.limits(wet)
	if lim.is_empty(): return {"within_proxy_limits":false,"reason":"invalid_wetness"}
	var target: float=clampf(GAIN*(reference_v-float(state.v)),float(lim.min_a),float(lim.max_a))
	return Longitudinal.candidate(float(state.v),float(state.a),target,wet)

# Integrate the actual command over one accepted interval. An independently
# injected jerk disturbance represents tracking error, not real tire physics.
# Reject an infeasible actual interval atomically; never clamp the state.
static func execute(state: Dictionary,arm: Dictionary,dt: float,wet: float,disturbance: float=0.0) -> Dictionary:
	var out: Dictionary={"ok":false,"reason":"invalid_input","state":state.duplicate(true),"motion_authorized":false,"sporting_ready":false}
	if not _valid_state(state) or not is_finite(dt) or dt<0.05-1e-9 or dt>1.000001 or not is_finite(disturbance): return out
	var lim: Dictionary=Longitudinal.limits(wet)
	if lim.is_empty() or arm.get("within_proxy_limits")!=true: return out
	for k in ["initial_speed_mps","initial_accel_mps2","target_accel_mps2","jerk_proxy_mps3"]:
		if not Longitudinal._num(arm.get(k)): return out
	if float(arm.initial_speed_mps)!=float(state.v) or float(arm.initial_accel_mps2)!=float(state.a):
		out.reason="stale_plan"
		return out
	var certified: Dictionary=Longitudinal.candidate(float(state.v),float(state.a),float(arm.target_accel_mps2),wet)
	if not certified.within_proxy_limits or certified.jerk_proxy_mps3!=arm.jerk_proxy_mps3:
		out.reason="invalid_plan"
		return out
	var j: float=float(arm.jerk_proxy_mps3)+disturbance
	var v: float=float(state.v)
	var a: float=float(state.a)
	var next_a: float=a+j*dt
	var next_v: float=v+a*dt+0.5*j*dt*dt
	var lo: float=minf(v,next_v)
	var hi: float=maxf(v,next_v)
	if j!=0.0:
		var extremum: float=-a/j
		if extremum>0.0 and extremum<dt:
			var speed: float=v+a*extremum+0.5*j*extremum*extremum
			lo=minf(lo,speed)
			hi=maxf(hi,speed)
	if not is_finite(j) or absf(j)>float(lim.max_jerk) or minf(a,next_a)<float(lim.min_a) or maxf(a,next_a)>float(lim.max_a) or lo<0.0 or hi>120.0:
		out.reason="actual_interval_limit_veto"
		return out
	var next_s: float=float(state.s)+v*dt+0.5*a*dt*dt+j*dt*dt*dt/6.0
	if not is_finite(next_s): return out
	out.ok=true
	out.reason="lab_step_only"
	out.state={"s":next_s,"v":next_v,"a":next_a}
	out["actual_jerk"]=j
	return out

# Same old plan origin; no silent reset. A new independent laboratory segment
# may be studied after rejection, but it is NOT a splice or a sporting recovery.
static func audit(previous: Dictionary,observed: Dictionary,old: Dictionary,fresh: Dictionary,dt: float,wet: float,forecasts: Array=[],missing: int=0) -> Dictionary:
	var result: Dictionary={"comparable":false,"motion_authorized":false,"sporting_ready":false}
	if not _valid_state(previous) or not _valid_state(observed): return result
	if observed.s<previous.s: return result
	if old.get("initial_speed_mps")!=previous.v or old.get("initial_accel_mps2")!=previous.a or fresh.get("initial_speed_mps")!=observed.v or fresh.get("initial_accel_mps2")!=observed.a: return result
	return Compare.compare(old,fresh,float(observed.s)-float(previous.s),dt,wet,forecasts,missing)
