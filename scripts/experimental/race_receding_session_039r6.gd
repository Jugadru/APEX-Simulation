extends "res://scripts/experimental/race_trajectory_session_039r5.gd"
## Extra bounded previous accepted window; inherited memory is unchanged.
const Compare=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
var _prior_window: Array=[]
var _prior_plan: Dictionary={}
var _current_plan: Dictionary={}
var _report: Dictionary={}

func sample(session: Object,epoch: String) -> Dictionary:
	var prior: Array=_history.duplicate()
	var result: Dictionary=super.sample(session,epoch)
	if result.ok:
		_prior_window=prior
		_prior_plan=_current_plan
		_current_plan={}
		_report={}
	return result

func _make_report() -> Dictionary:
	var out: Dictionary={"valid":false,"status":"warmup","drivers":[],"epoch":_key,"last_tick":_tick,"geometry_status":"blocked_unverified_metric_pose","rear_and_lateral_coverage":false,"motion_authorized":false,"sporting_ready":false}
	if _history.size()<2: return out
	if _current_plan.is_empty(): _current_plan=assess_trajectory(_history)
	if not _current_plan.valid: return out
	out.valid=true
	out.status="diagnostic_only"
	if _prior_window.is_empty(): return out
	if _prior_plan.is_empty(): _prior_plan=assess_trajectory(_prior_window)
	var prediction: Dictionary=assess_prediction(_history)
	if not prediction.valid:
		out.valid=false
		out.status="invalid_prediction"
		return out
	var before: Dictionary={}
	for row in _prior_plan.get("drivers",[]): before[row.car_id]=row
	var peers: Dictionary={}
	var missing: Dictionary={}
	for p in prediction.predictions:
		if not peers.has(p.car_id): peers[p.car_id]=[]
		peers[p.car_id].append(p)
	for p in prediction.abstentions: missing[p.car_id]=int(missing.get(p.car_id,0))+1
	var elapsed: float=float(_history[-1].time)-float(_prior_window[-1].time)
	var lap_m: float=float(_history[-1].track.lap_km)*1000.0
	out["elapsed_s"]=elapsed
	out["previous_tick"]=_tick-_stride
	out["observed_until_s"]=float(_history[-1].time)
	for d in _current_plan.drivers:
		var row: Dictionary={"car_id":d.car_id,"status":"abstain","reason":"prior_or_current_unavailable","comparisons":[],"motion_authorized":false,"sporting_ready":false}
		out.drivers.append(row)
		var old: Dictionary=before.get(d.car_id,{})
		if d.status!="diagnostic_candidates" or old.get("status")!="diagnostic_candidates": continue
		var advance: float=(float(d.initial_progress)-float(old.initial_progress))*lap_m
		if not is_finite(advance) or advance<0.0:
			row.reason="invalid_observed_advance"
			continue
		row.status="compared"
		row.reason="diagnostic_only"
		row["observed_advance_m"]=advance
		row["current_initial_speed_mps"]=d.speed_proxy_mps
		row["current_initial_accel_mps2"]=d.accel_proxy_mps2
		for i in range(3):
			var c: Dictionary=Compare.compare(old.arms[i],d.arms[i],advance,elapsed,d.wetness,peers.get(d.car_id,[]),int(missing.get(d.car_id,0)))
			c["name"]=d.arms[i].name
			row.comparisons.append(c)
	return out

func replan_view() -> Dictionary:
	# Lazy, deterministic derived cache; no new work on repeated reads.
	# Invalid/rejected samples leave all accepted windows and caches unchanged.
	if _report.is_empty(): _report=_make_report()
	return _report.duplicate(true)
