extends RefCounted
## 39R.4: causal signed longitudinal gap extrapolation, not a maneuver.
## Heuristic uncertainty radii are NOT calibrated confidence intervals.
const HORIZONS: Array[float]=[0.4,1.0,2.0]
const MAX_ACCEL: float=8.0
const MAX_REL_SPEED: float=120.0

static func _finite_number(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(float(x))

static func _invalid_forecast() -> Dictionary:
	return {"valid":false,"forecasts":[],"motion_authorized":false,"sporting_ready":false}

static func predict(samples: Array) -> Dictionary:
	if samples.size()<3 or samples.size()>11: return _invalid_forecast()
	var velocities: Array[float]=[]
	var steps: Array[float]=[]
	for i in range(samples.size()):
		var s: Variant=samples[i]
		if not s is Dictionary or not _finite_number(s.get("time")) or not _finite_number(s.get("gap_m")): return _invalid_forecast()
		if float(s.gap_m)<=0.0 or float(s.gap_m)>60.0: return _invalid_forecast()
		if i==0: continue
		var dt: float=float(s.time)-float(samples[i-1].time)
		if dt<0.05 or dt>1.000001: return _invalid_forecast()
		var v: float=(float(s.gap_m)-float(samples[i-1].gap_m))/dt
		if absf(v)>MAX_REL_SPEED: return _invalid_forecast()
		velocities.append(v)
		steps.append(dt)
	if float(samples[-1].time)-float(samples[0].time)>2.000001: return _invalid_forecast()
	var v: float=velocities[-1]
	var a_raw: float=(v-velocities[-2])/(0.5*(steps[-1]+steps[-2]))
	var acceleration: float=clampf(a_raw,-MAX_ACCEL,MAX_ACCEL)
	var residual_rate: float=0.0
	for i in range(1,velocities.size()):
		residual_rate=maxf(residual_rate,absf(velocities[i]-velocities[i-1]))
	var forecasts: Array=[]
	for h in HORIZONS:
		var cv: float=float(samples[-1].gap_m)+v*h
		var correction: float=acceleration*(0.5*steps[-1]*h+0.5*h*h)/(1.0+h)
		var ca: float=cv+correction
		var radius: float=0.5+0.5*h+residual_rate*h+0.5*MAX_ACCEL*h*h
		forecasts.append({"horizon_s":h,"cv_gap_m":cv,"ca_gap_m":ca,"cv_radius_m":radius,"ca_radius_m":radius+absf(correction)})
	return {"valid":true,"observed_until_s":float(samples[-1].time),"sample_count":samples.size(),"relative_speed_mps":v,"relative_accel_mps2":acceleration,"accel_clamped":a_raw!=acceleration,"residual_rate_mps":residual_rate,"forecasts":forecasts,"motion_authorized":false,"sporting_ready":false}
