extends RefCounted
## Stage 33: individual judgement over consecutive observed opportunities.
## Fictional existing driver traits, not real driver measurements.
## No attack command, geometry override, RNG, speed, grip or state changes.
const Observer=preload("res://scripts/experimental/race_opportunity_observer.gd")
const MAX_FRAMES: int=16

static func _bounded(data: Dictionary,key: String,maximum: float) -> bool:
	var v: Variant=data.get(key,null)
	return (v is float or v is int) and is_finite(float(v)) and float(v)>=0.0 and float(v)<=maximum

static func policy(car: Dictionary,weather: Dictionary) -> Dictionary:
	for key in ["risk_tolerance","skill","spatial_awareness","wear"]:
		if not _bounded(car,key,100.0): return {}
	if not car.get("driver_soul",null) is Dictionary: return {}
	var soul: Dictionary=car.driver_soul
	if str(soul.get("version",""))!="3.0": return {}
	for key in ["initiative","confidence","pressure","focus"]:
		if not _bounded(soul,key,1.0): return {}
	if not _bounded(weather,"wetness_factor",1.0): return {}
	var risk: float=float(car.risk_tolerance)/100.0
	var skill: float=float(car.skill)/100.0
	var awareness: float=float(car.spatial_awareness)/100.0
	var initiative: float=float(soul.initiative)
	var confidence: float=float(soul.confidence)
	var pressure: float=float(soul.pressure)
	var focus: float=float(soul.focus)
	var wear: float=float(car.wear)/100.0
	var wet: float=float(weather.wetness_factor)
	# More patience for cautious drivers and under adverse conditions.
	# All terms are explicit, provisional gameplay judgement only.
	var caution: float=clampf(0.22*(1.0-risk)+0.13*(1.0-skill)+0.15*(1.0-awareness)+0.10*(1.0-initiative)+0.10*(1.0-confidence)+0.10*pressure+0.10*(1.0-focus)+0.10*wear+0.25*wet,0.0,1.0)
	return {"caution":caution,"required_evidence_s":0.4+1.6*caution,"required_closing_mps":0.5+1.5*caution}

static func _by_id(rows: Array) -> Dictionary:
	var out: Dictionary={}
	for row in rows: out[int(row.car_id)]=row
	return out

# Caller owns session identity and consecutive snapshot collection.
# Recalculate all observations; caller cannot supply a forged opportunity
# flag or accumulated evidence counter. Any invalid interval fails closed.
static func assess(frames: Array) -> Dictionary:
	var invalid: Dictionary={"valid":false,"reason":"invalid_history","judgements":[],"motion_authorized":false,"sporting_ready":false}
	if frames.size()<2 or frames.size()>MAX_FRAMES: return invalid
	var intervals: Array=[]
	for i in range(1,frames.size()):
		if not frames[i-1] is Dictionary or not frames[i] is Dictionary: return invalid
		var obs: Dictionary=Observer.observe(frames[i-1],frames[i])
		if not bool(obs.get("valid",false)): return invalid
		intervals.append({"dt":float(obs.dt_s),"rows":_by_id(obs.observations)})
	var current: Dictionary=frames[-1]
	if not current.get("weather",null) is Dictionary: return invalid
	var cars: Dictionary=_by_id([])
	for c in current.cars: cars[int(c.id)]=c
	var latest: Dictionary=intervals[-1].rows
	var ids: Array=latest.keys()
	ids.sort()
	var judgements: Array=[]
	for id in ids:
		var row: Dictionary=latest[id]
		var p: Dictionary=policy(cars[id],current.weather)
		var result: Dictionary={"car_id":id,"rival_id":int(row.rival_id),"observed_opportunity":bool(row.opportunity),"planning_ready":false,"evidence_s":0.0,"reason":"invalid_driver_traits","policy":p,"motion_authorized":false,"sporting_ready":false}
		if p.is_empty():
			judgements.append(result)
			continue
		if not bool(row.opportunity):
			result.reason="observer_veto"
			judgements.append(result)
			continue
		# Evidence must be contiguous, for this same rival, and meet this
		# driver's current closing threshold throughout. No cross-rival credit.
		for i in range(intervals.size()-1,-1,-1):
			var interval: Dictionary=intervals[i]
			var prior: Dictionary=interval.rows.get(id,{})
			if not bool(prior.get("opportunity",false)) or int(prior.get("rival_id",-2))!=int(row.rival_id) or float(prior.get("closing_mps",0.0))<float(p.required_closing_mps): break
			result.evidence_s=float(result.evidence_s)+float(interval.dt)
		if float(row.get("closing_mps",0.0))<float(p.required_closing_mps):
			result.reason="individual_closing_threshold"
		elif float(result.evidence_s)+0.000000001<float(p.required_evidence_s):
			result.reason="build_same_rival_evidence"
		else:
			result.planning_ready=true
			result.reason="consider_metric_candidates_only"
		judgements.append(result)
	return {"valid":true,"judgements":judgements,"motion_authorized":false,"sporting_ready":false}
