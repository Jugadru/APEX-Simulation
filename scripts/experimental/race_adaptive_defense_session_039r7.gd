extends "res://scripts/experimental/race_receding_session_039r6.gd"
## Rear awareness in declared lap-progress units, not lateral/metric pose.
const RearPolicy=preload("res://scripts/experimental/race_rear_defense_policy_039r7.gd")
const RearObserver=preload("res://scripts/experimental/race_opportunity_observer.gd")
const RearJudgement=preload("res://scripts/experimental/race_driver_judgement_033.gd")
const RearForecast=preload("res://scripts/experimental/race_gap_prediction_039r4.gd")
var _defense_cache: Dictionary={}

static func _rear_order(a: Dictionary,b: Dictionary) -> bool:
	if float(a.gap_m)==float(b.gap_m): return int(a.pursuer_id)<int(b.pursuer_id)
	return float(a.gap_m)<float(b.gap_m)

static func assess_defense(frames: Array) -> Dictionary:
	var out: Dictionary={"valid":false,"drivers":[],"geometry_status":"blocked_unverified_metric_pose","lateral_coverage":false,"motion_authorized":false,"sporting_ready":false}
	if frames.size()<2 or frames.size()>11: return out
	var clean: Array=[]
	var indexed: Array=[]
	for frame in frames:
		if not frame is Dictionary: return out
		var p: Dictionary=_project(frame)
		if p.is_empty(): return out
		if not clean.is_empty() and not RearObserver.observe(clean[-1],p).valid: return out
		clean.append(p)
		indexed.append(RearObserver._index(p))
	if float(clean[-1].time)-float(clean[0].time)>2.000001: return out
	var latest: Dictionary=indexed[-1]
	var ids: Array=latest.keys()
	ids.sort()
	var lap_m: float=float(clean[-1].track.lap_km)*1000.0
	for id in ids:
		var defender: Dictionary=latest[id]
		var d: Dictionary={"car_id":id,"intent":"monitor","reason":"inactive_defender","nearest_id":-1,"threats":[],"motion_authorized":false,"sporting_ready":false}
		out.drivers.append(d)
		if not RearObserver._active(defender): continue
		d.reason="no_observed_rear_pair"
		var policy: Dictionary=RearJudgement.policy(defender,clean[-1].weather)
		d["policy"]=policy
		for rid in ids:
			if rid==id or not RearObserver._active(latest[rid]): continue
			var diff: float=float(defender.progress)-float(latest[rid].progress)
			var gap: float=fposmod(diff,1.0)*lap_m
			if not is_finite(gap) or gap>60.0: continue
			var t: Dictionary={"pursuer_id":rid,"gap_m":gap,"position_target":diff>0.0 and diff<0.5,"screened":false,"evidence_s":0.0,"closing_mps":null,"lower_gap_m":null,"forecast_available":false}
			d.threats.append(t)
		d.threats.sort_custom(_rear_order)
		for i in range(d.threats.size()):
			var t: Dictionary=d.threats[i]
			var rid: int=t.pursuer_id
			t.screened=i>0 or (d.threats.size()>1 and float(d.threats[1].gap_m)==float(d.threats[0].gap_m))
			if t.position_target:
				# Same signed forward gap as the pursuer's attack view.
				var samples: Array=_pair_history(indexed,clean,rid,id,lap_m)
				t["sample_count"]=samples.size()
				if samples.size()>=2:
					var dt: float=float(samples[-1].time)-float(samples[-2].time)
					t.closing_mps=(float(samples[-2].gap_m)-float(samples[-1].gap_m))/dt
					if not policy.is_empty():
						for k in range(samples.size()-1,0,-1):
							var interval: float=float(samples[k].time)-float(samples[k-1].time)
							var closing: float=(float(samples[k-1].gap_m)-float(samples[k].gap_m))/interval
							if closing<float(policy.required_closing_mps) or float(samples[k].gap_m)<8.0 or (float(samples[k].gap_m)-8.0)/closing>8.0: break
							t.evidence_s=float(t.evidence_s)+interval
				var predicted: Dictionary=RearForecast.predict(samples)
				if predicted.valid:
					var lower: float=INF
					for k in range(2):
						var f: Dictionary=predicted.forecasts[k]
						lower=minf(lower,minf(float(f.cv_gap_m)-float(f.cv_radius_m),float(f.ca_gap_m)-float(f.ca_radius_m)))
					t.lower_gap_m=lower
					t.forecast_available=true
			var decision: Dictionary=RearPolicy.evaluate(t,policy)
			t["decision"]=decision
		if not d.threats.is_empty():
			var nearest: Dictionary=d.threats[0]
			d.nearest_id=nearest.pursuer_id
			d.intent=nearest.decision.intent
			d.reason=nearest.decision.reason
	out.valid=true
	out["observed_until_s"]=float(clean[-1].time)
	return out

func begin(session: Object,epoch: String,stride: int=5) -> Dictionary:
	var result: Dictionary=super.begin(session,epoch,stride)
	if result.ok: _defense_cache={}
	return result

func sample(session: Object,epoch: String) -> Dictionary:
	var result: Dictionary=super.sample(session,epoch)
	if result.ok: _defense_cache={}
	return result

func defense_view() -> Dictionary:
	if _defense_cache.is_empty():
		_defense_cache=assess_defense(_history)
		_defense_cache["epoch"]=_key
		_defense_cache["last_tick"]=_tick
	return _defense_cache.duplicate(true)
