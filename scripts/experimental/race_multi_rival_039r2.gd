extends "res://scripts/experimental/race_battle_memory_039r1.gd"
## 39R.2: separate, passive multi-rival view of the accepted 39R.1 history.
## Inherited begin/sample/view remain unchanged; no second sporting authority.
## Forward longitudinal awareness only. Screened does not mean physical contact.
const LegacyObserver=preload("res://scripts/experimental/race_opportunity_observer.gd")
const LegacyJudgement=preload("res://scripts/experimental/race_driver_judgement_033.gd")

static func _invalid() -> Dictionary:
	return {"valid":false,"reason":"invalid_history","baseline":[],"pairs":[],"motion_authorized":false,"sporting_ready":false}

static func _ordered(a: Dictionary,b: Dictionary) -> bool:
	if float(a.center_gap_m)==float(b.center_gap_m): return int(a.rival_id)<int(b.rival_id)
	return float(a.center_gap_m)<float(b.center_gap_m)

static func _interval(previous: Dictionary,current: Dictionary,legacy: Dictionary) -> Dictionary:
	var before: Dictionary=LegacyObserver._index(previous)
	var after: Dictionary=LegacyObserver._index(current)
	var ids: Array=after.keys()
	ids.sort()
	var lap_m: float=float(current.track.lap_km)*1000.0
	var dt: float=float(legacy.dt_s)
	var rows: Array=[]
	var by_actor: Dictionary={}
	for id in ids:
		var actor: Dictionary=after[id]
		var old: Dictionary=before[id]
		if not LegacyObserver._active(actor) or not LegacyObserver._active(old): continue
		var nearby: Array=[]
		for rid in ids:
			if rid==id: continue
			var rival: Dictionary=after[rid]
			var prior: Dictionary=before[rid]
			if not LegacyObserver._active(rival): continue
			var gap: float=fposmod(float(rival.progress)-float(actor.progress),1.0)*lap_m
			if gap>LegacyObserver.MAX_GAP_M: continue
			var row: Dictionary={"car_id":id,"rival_id":rid,"center_gap_m":gap,"opportunity":false,"reason":"rival_inactive","intervening_ids":[],"longitudinally_screened":false,"motion_authorized":false,"sporting_ready":false}
			if not LegacyObserver._active(prior):
				pass
			elif gap<LegacyObserver.MIN_GAP_M:
				row.reason="too_close_or_overlap"
			elif float(rival.progress)<=float(actor.progress) or float(rival.progress)-float(actor.progress)>=0.5 or float(prior.progress)<=float(old.progress) or float(prior.progress)-float(old.progress)>=0.5:
				row.reason="physical_rival_not_position_target"
			else:
				var speed: float=(float(actor.progress)-float(old.progress))*lap_m/dt
				var rival_speed: float=(float(rival.progress)-float(prior.progress))*lap_m/dt
				if not is_finite(speed) or not is_finite(rival_speed) or speed<0.0 or rival_speed<0.0 or speed>120.0 or rival_speed>120.0:
					row.reason="invalid_observed_motion"
				else:
					var closing: float=speed-rival_speed
					row["closing_mps"]=closing
					row.reason="not_closing"
					if closing>=LegacyObserver.MIN_CLOSING_MPS:
						var eta: float=(gap-LegacyObserver.MIN_GAP_M)/closing
						row["linear_eta_to_min_gap_s"]=eta
						row.opportunity=eta<=LegacyObserver.HORIZON_S
						row.reason="closing_opportunity_only" if row.opportunity else "outside_horizon"
			nearby.append(row)
		nearby.sort_custom(_ordered)
		var actor_pairs: Dictionary={}
		for row in nearby:
			var intermediates: Array=[]
			for other in nearby:
				if other.rival_id!=row.rival_id and float(other.center_gap_m)<=float(row.center_gap_m):
					intermediates.append(other.rival_id)
			row.intervening_ids=intermediates
			row.longitudinally_screened=not intermediates.is_empty()
			actor_pairs[row.rival_id]=row
			rows.append(row)
		by_actor[id]=actor_pairs
	return {"dt":dt,"rows":rows,"by_actor":by_actor}

static func assess_multiple(frames: Array) -> Dictionary:
	if frames.size()<2 or frames.size()>11: return _invalid()
	var projected: Array=[]
	for frame in frames:
		if not frame is Dictionary: return _invalid()
		var clean: Dictionary=_project(frame)
		if clean.is_empty(): return _invalid()
		projected.append(clean)
	if float(projected[-1].time)-float(projected[0].time)>2.000001: return _invalid()
	var intervals: Array=[]
	for i in range(1,projected.size()):
		var legacy: Dictionary=LegacyObserver.observe(projected[i-1],projected[i])
		if not bool(legacy.get("valid",false)): return _invalid()
		intervals.append(_interval(projected[i-1],projected[i],legacy))
	var baseline: Dictionary=LegacyJudgement.assess(projected)
	if not bool(baseline.get("valid",false)): return _invalid()
	var latest: Dictionary=intervals[-1]
	var actors: Dictionary=LegacyObserver._index(projected[-1])
	var pairs: Array=[]
	for row in latest.rows:
		var result: Dictionary=row.duplicate(true)
		var policy: Dictionary=LegacyJudgement.policy(actors[row.car_id],projected[-1].weather)
		result["evidence_s"]=0.0
		result["planning_ready"]=false
		result["policy"]=policy
		if not policy.is_empty() and bool(row.opportunity):
			for i in range(intervals.size()-1,-1,-1):
				var interval: Dictionary=intervals[i]
				var prior_pairs: Dictionary=interval.by_actor.get(row.car_id,{})
				var prior: Dictionary=prior_pairs.get(row.rival_id,{})
				if not bool(prior.get("opportunity",false)) or float(prior.get("closing_mps",0.0))<float(policy.required_closing_mps): break
				result.evidence_s=float(result.evidence_s)+float(interval.dt)
			result.planning_ready=float(result.evidence_s)+0.000000001>=float(policy.required_evidence_s)
		# Readiness is a pair-level diagnostic, even if screened. Never an action.
		result["unscreened_ready"]=bool(result.planning_ready) and not bool(result.longitudinally_screened)
		pairs.append(result)
	return {"valid":true,"reason":"observed","baseline":baseline.judgements,"pairs":pairs,"motion_authorized":false,"sporting_ready":false}

func multi_view() -> Dictionary:
	# Recompute on demand from the exact accepted, bounded session history.
	# Rejected samples do not change the inherited history or either view.
	var result: Dictionary=assess_multiple(_history)
	result["last_tick"]=_tick
	result["epoch"]=_key
	return result
