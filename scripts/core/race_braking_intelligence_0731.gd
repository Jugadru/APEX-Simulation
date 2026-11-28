extends RefCounted
## 047 planning layer above the immutable longitudinal 069 force model.
## Never raises the 046 speed cap, changes traction, adds RNG, or moves cars.
const L = preload("res://scripts/core/race_longitudinal_069.gd")
const KEY := "braking_intelligence_0731"

static func utilization(car: Dictionary, weather: Dictionary) -> float:
	var skill: float=clampf(float(car.get("skill",80.0))/100.0,0.0,1.0)
	var risk: float=clampf(float(car.get("risk_tolerance",55.0))/100.0,0.0,1.0)
	var wet: float=clampf(float(weather.get("wetness_factor",0.0)),0.0,1.0)
	var wear: float=clampf(float(car.get("wear",0.0))/100.0,0.0,1.0)
	return clampf(0.78+0.14*skill+0.06*risk-0.09*wet-0.05*wear,0.65,0.98)

static func plan(car: Dictionary, curve: Dictionary, pace_s: float, lap_m: float, weather: Dictionary) -> Dictionary:
	var envelope: Dictionary=L.motion_envelope(car,curve,pace_s,lap_m,weather)
	var baseline: float=float(envelope.target)
	var previous: float=float(envelope.previous)
	var fraction: float=utilization(car,weather)
	var nominal: float=lap_m/maxf(1.0,pace_s)*float(curve.legacy_factor)
	var future: float=L.corner_speed(nominal,float(curve.ahead_load),float(curve.mean))
	# A driver plans toward the forecast corner speed BEFORE the local
	# load peaks. The preview is the existing 60m profile, not a fake boost.
	# A conservative driver looks further into that preview; an expert
	# delays relative to that driver, still below the original physical cap.
	var preview_weight: float=clampf(1.0-fraction,0.02,0.35)
	var target: float=baseline
	if float(curve.ahead_load)>float(curve.load)+0.000001 and future<baseline:
		target=lerpf(baseline,future,preview_weight)
	# Also retain a SI braking-distance reserve for sharp forward apices.
	# Use the existing conservative rate model with shorter usable distance.
	var traction: float=L.grip(car,weather)
	for corner in curve.get("corners",[]):
		var distance: float=fposmod(float(corner.apex)-float(curve.progress),1.0)*lap_m
		if distance>220.0: continue
		var apex_speed: float=L.corner_speed(nominal,float(corner.severity),float(curve.mean))
		if apex_speed>=target: continue
		var braking: float=float(L.rates(apex_speed,traction).brake)*fraction
		target=minf(target,L.braking_cap(apex_speed,braking,maxf(0.0,distance-previous*preview_weight*0.6)))
	return {"previous":previous,"target":target,"baseline_target_mps":baseline,"limits":envelope.limits,"utilization":fraction,"reserve_active":target<baseline-0.000001}

static func propose(car: Dictionary, curve: Dictionary, pace_s: float, lap_m: float, driving_dt: float, weather: Dictionary) -> Dictionary:
	var p: Dictionary=plan(car,curve,pace_s,lap_m,weather)
	var previous: float=float(p.previous)
	var target: float=float(p.target)
	var limits: Dictionary=p.limits
	var movement: Dictionary=L.integrate(previous,target,float(limits.accel),float(limits.brake),driving_dt)
	# Real proposal delta under identical initial conditions. A reduced
	# target does not necessarily change motion during a saturated tick.
	var effect: float=0.0
	if bool(p.reserve_active):
		var baseline: Dictionary=L.integrate(previous,float(p.baseline_target_mps),float(limits.accel),float(limits.brake),driving_dt)
		effect=maxf(0.0,float(baseline.distance_m)-float(movement.distance_m))
	movement[KEY]={"utilization":p.utilization,"target_mps":target,"baseline_target_mps":p.baseline_target_mps,"braking":target<previous,"reserve_active":p.reserve_active,"proposal_distance_reduction_m":effect}
	return movement

static func attack_allows(car: Dictionary, curve: Dictionary, pace_s: float, lap_m: float, weather: Dictionary) -> bool:
	if not car.has(L.KEY) or lap_m<=300.0: return true
	var speed: float=clampf(float(car[L.KEY]),0.0,L.MAX_MPS)
	var nominal: float=lap_m/maxf(1.0,pace_s)*float(curve.legacy_factor)
	var traction: float=L.grip(car,weather)
	var fraction: float=utilization(car,weather)
	var reaction_distance: float=speed*(0.15+0.6*(1.0-fraction))
	for corner in curve.get("corners",[]):
		var distance: float=fposmod(float(corner.apex)-float(curve.progress),1.0)*lap_m
		if distance>220.0: continue
		var target: float=L.corner_speed(nominal,float(corner.severity),float(curve.mean))
		if speed<=target+3.0: continue
		var required: float=L.braking_distance(speed,target,float(L.rates(target,traction).brake)*fraction)
		if distance<required+reaction_distance: return false
	return true
