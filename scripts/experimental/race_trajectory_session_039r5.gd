extends "res://scripts/experimental/race_prediction_session_039r4.gd"
## No lane conversion, physical pose, road boundary, tire-force or clearance proof.
## Preserve all inherited views; no control consumer.
const Longitudinal=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const ActorObserver=preload("res://scripts/experimental/race_opportunity_observer.gd")

static func _trajectory_invalid() -> Dictionary:
	return {"valid":false,"status":"invalid_history","drivers":[],"geometry_status":"blocked_unverified_metric_pose","motion_authorized":false,"sporting_ready":false}

static func assess_trajectory(frames: Array) -> Dictionary:
	var prediction: Dictionary=assess_prediction(frames)
	if not prediction.valid: return _trajectory_invalid()
	var clean: Array=[]
	var indexed: Array=[]
	for frame in frames:
		var projected: Dictionary=_project(frame)
		clean.append(projected)
		indexed.append(ActorObserver._index(projected))
	var current: Dictionary=clean[-1]
	var wet: Variant=current.weather.get("wetness_factor")
	var lim: Dictionary=Longitudinal.limits(float(wet)) if Longitudinal._num(wet) else {}
	var forecasts_by_actor: Dictionary={}
	var missing_by_actor: Dictionary={}
	for p in prediction.predictions:
		if not forecasts_by_actor.has(p.car_id): forecasts_by_actor[p.car_id]=[]
		forecasts_by_actor[p.car_id].append(p)
	for p in prediction.abstentions:
		missing_by_actor[p.car_id]=int(missing_by_actor.get(p.car_id,0))+1
	var ids: Array=indexed[-1].keys()
	ids.sort()
	var drivers: Array=[]
	for id in ids:
		var row: Dictionary={"car_id":id,"status":"abstain","reason":"insufficient_ego_history","arms":[],"geometry_status":"blocked_unverified_metric_pose","motion_authorized":false,"sporting_ready":false}
		drivers.append(row)
		if clean.size()<3: continue
		if lim.is_empty():
			row.reason="invalid_wetness"
			continue
		var old: Dictionary=indexed[-3][id]
		var middle: Dictionary=indexed[-2][id]
		var now: Dictionary=indexed[-1][id]
		if not ActorObserver._active(old) or not ActorObserver._active(middle) or not ActorObserver._active(now):
			row.reason="inactive_ego"
			continue
		var dt0: float=float(clean[-2].time)-float(clean[-3].time)
		var dt1: float=float(current.time)-float(clean[-2].time)
		var lap_m: float=float(current.track.lap_km)*1000.0
		var v0: float=(float(middle.progress)-float(old.progress))*lap_m/dt0
		var v1: float=(float(now.progress)-float(middle.progress))*lap_m/dt1
		var a: float=(v1-v0)/(0.5*(dt0+dt1))
		if not is_finite(v0) or not is_finite(v1) or not is_finite(a) or v0<0.0 or v0>120.0 or v1<0.0 or v1>120.0:
			row.reason="invalid_ego_motion"
			continue
		if a<float(lim.min_a) or a>float(lim.max_a):
			row.reason="initial_acceleration_outside_proxy"
			continue
		row.status="diagnostic_candidates"
		row.reason="geometry_and_physics_unverified"
		row["initial_progress"]=float(now.progress)
		row["speed_proxy_mps"]=v1
		row["accel_proxy_mps2"]=a
		row["observed_until_s"]=float(current.time)
		row["wetness"]=float(wet)
		var peers: Array=forecasts_by_actor.get(id,[])
		var missing: int=int(missing_by_actor.get(id,0))
		row["forward_forecasts"]=peers.size()
		row["forward_abstentions"]=missing
		for option in [{"name":"lift_brake","target":lim.brake_target},{"name":"neutral","target":0.0},{"name":"gain","target":lim.gain_target}]:
			var arm: Dictionary=Longitudinal.candidate(v1,a,float(option.target),float(wet))
			arm["name"]=option.name
			arm["screen"]=Longitudinal.screen(arm,peers,missing)
			row.arms.append(arm)
	return {"valid":true,"status":"diagnostic_only","drivers":drivers,"geometry_status":"blocked_unverified_metric_pose","rear_and_lateral_coverage":false,"motion_authorized":false,"sporting_ready":false}

func trajectory_view() -> Dictionary:
	var result: Dictionary=assess_trajectory(_history)
	result["epoch"]=_key
	result["last_tick"]=_tick
	return result
