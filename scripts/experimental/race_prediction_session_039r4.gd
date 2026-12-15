extends "res://scripts/experimental/race_utility_session_039r3.gd"
## 39R.4: opt-in, read-only forecast from accepted 39R.1 history.
const GapModel=preload("res://scripts/experimental/race_gap_prediction_039r4.gd")
const GapObserver=preload("res://scripts/experimental/race_opportunity_observer.gd")

static func _prediction_invalid() -> Dictionary:
	return {"valid":false,"predictions":[],"abstentions":[],"motion_authorized":false,"sporting_ready":false}

static func _pair_history(indexed: Array,frames: Array,id: int,rid: int,lap_m: float) -> Array:
	var samples: Array=[]
	for i in range(frames.size()-1,-1,-1):
		var a: Dictionary=indexed[i][id]
		var b: Dictionary=indexed[i][rid]
		if not GapObserver._active(a) or not GapObserver._active(b): break
		var gap: float=(float(b.progress)-float(a.progress))*lap_m
		if not is_finite(gap) or gap<=0.0 or gap>60.0: break
		if not samples.is_empty():
			var dt: float=float(frames[i+1].time)-float(frames[i].time)
			var va: float=(float(indexed[i+1][id].progress)-float(a.progress))*lap_m/dt
			var vb: float=(float(indexed[i+1][rid].progress)-float(b.progress))*lap_m/dt
			if not is_finite(va) or not is_finite(vb) or va<0.0 or vb<0.0 or va>120.0 or vb>120.0: break
		samples.push_front({"time":float(frames[i].time),"gap_m":gap})
	return samples

static func assess_prediction(frames: Array) -> Dictionary:
	var observed: Dictionary=assess_multiple(frames)
	if not observed.valid: return _prediction_invalid()
	var clean: Array=[]
	var indexed: Array=[]
	for frame in frames:
		var projected: Dictionary=_project(frame)
		clean.append(projected)
		indexed.append(GapObserver._index(projected))
	var lap_m: float=float(clean[-1].track.lap_km)*1000.0
	var predictions: Array=[]
	var abstentions: Array=[]
	for row in observed.pairs:
		var id: int=row.car_id
		var rid: int=row.rival_id
		var samples: Array=_pair_history(indexed,clean,id,rid,lap_m)
		var prediction: Dictionary=GapModel.predict(samples)
		if not prediction.valid:
			abstentions.append({"car_id":id,"rival_id":rid,"reason":"insufficient_contiguous_motion","sample_count":samples.size()})
			continue
		prediction["car_id"]=id
		prediction["rival_id"]=rid
		prediction["longitudinally_screened"]=row.longitudinally_screened
		prediction["planning_ready"]=row.planning_ready
		predictions.append(prediction)
	return {"valid":true,"predictions":predictions,"abstentions":abstentions,"motion_authorized":false,"sporting_ready":false}

func prediction_view() -> Dictionary:
	var result: Dictionary=assess_prediction(_history)
	result["epoch"]=_key
	result["last_tick"]=_tick
	return result
