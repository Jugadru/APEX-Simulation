extends RefCounted
## 39R.3: deterministic diagnostic utility, never a sporting decision.
## Inputs are trusted recomputed Stage39R.2 rows, not player commands.
const HOLD_SCORE: int=300
const SCHEMA: int=1

static func _bounded(value: Variant,low: float,high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=low and float(value)<=high

static func score_pair(row: Dictionary) -> Dictionary:
	var out: Dictionary={"score_milli":-1,"eligible":false,"reason":"invalid_evidence","components":{}}
	if row.get("planning_ready")!=true or row.get("opportunity")!=true:
		out.reason="observer_veto"
		return out
	if not row.get("policy") is Dictionary or not row.get("intervening_ids") is Array: return out
	var p: Dictionary=row.policy
	if not _bounded(p.get("caution"),0.0,1.0) or not _bounded(p.get("required_closing_mps"),0.5,2.0) or not _bounded(p.get("required_evidence_s"),0.4,2.0): return out
	if not _bounded(row.get("center_gap_m"),8.0,60.0) or not _bounded(row.get("closing_mps"),0.5,120.0) or not _bounded(row.get("linear_eta_to_min_gap_s"),0.0,8.0) or not _bounded(row.get("evidence_s"),0.0,2.000001): return out
	if float(row.closing_mps)<float(p.required_closing_mps) or float(row.evidence_s)+0.000000001<float(p.required_evidence_s): return out
	if absf(float(row.linear_eta_to_min_gap_s)-(float(row.center_gap_m)-8.0)/float(row.closing_mps))>0.000001: return out
	if not row.get("longitudinally_screened") is bool or bool(row.longitudinally_screened)!=(not row.intervening_ids.is_empty()): return out
	var closing: float=clampf((float(row.closing_mps)-float(p.required_closing_mps))/6.0,0.0,1.0)
	var evidence: float=clampf(float(row.evidence_s)/2.0,0.0,1.0)
	var urgency: float=1.0-float(row.linear_eta_to_min_gap_s)/8.0
	var near_penalty: float=1.0-clampf((float(row.center_gap_m)-8.0)/12.0,0.0,1.0)
	var caution: float=float(p.caution)
	var score: float=0.45*closing+0.35*evidence+0.20*urgency-0.45*caution-0.20*near_penalty
	out.score_milli=roundi(clampf(score,-1.0,1.0)*1000.0)
	out.components={"closing_surplus":closing,"evidence":evidence,"urgency":urgency,"caution":caution,"near_penalty":near_penalty}
	if row.longitudinally_screened or row.get("unscreened_ready")!=true:
		out.reason="longitudinal_screen"
	elif int(out.score_milli)<=HOLD_SCORE:
		out.reason="hold_utility"
	else:
		out.eligible=true
		out.reason="observe_candidate"
	return out

static func _invalid() -> Dictionary:
	return {"schema":SCHEMA,"valid":false,"decisions":[],"motion_authorized":false,"sporting_ready":false}

static func _rank(a: Dictionary,b: Dictionary) -> bool:
	if bool(a.eligible)!=bool(b.eligible): return bool(a.eligible)
	if int(a.score_milli)!=int(b.score_milli): return int(a.score_milli)>int(b.score_milli)
	return int(a.rival_id)<int(b.rival_id)

static func evaluate(observed: Dictionary) -> Dictionary:
	if observed.get("valid")!=true or observed.get("motion_authorized")!=false or observed.get("sporting_ready")!=false: return _invalid()
	if not observed.get("baseline") is Array or not observed.get("pairs") is Array: return _invalid()
	if observed.baseline.size()>40 or observed.pairs.size()>1560: return _invalid()
	var actors: Dictionary={}
	for row in observed.baseline:
		if not row is Dictionary or not row.get("car_id") is int or not row.get("rival_id") is int or not row.get("planning_ready") is bool: return _invalid()
		if int(row.car_id)<0 or actors.has(row.car_id): return _invalid()
		actors[row.car_id]={"baseline_rival":row.rival_id if row.planning_ready else -1,"options":[],"seen":{}}
	for row in observed.pairs:
		if not row is Dictionary or not row.get("car_id") is int or not row.get("rival_id") is int: return _invalid()
		if not actors.has(row.car_id) or int(row.rival_id)<0 or row.car_id==row.rival_id: return _invalid()
		var actor: Dictionary=actors[row.car_id]
		if actor.seen.has(row.rival_id): return _invalid()
		actor.seen[row.rival_id]=true
		var option: Dictionary=score_pair(row)
		option["rival_id"]=row.rival_id
		actor.options.append(option)
	var ids: Array=actors.keys()
	ids.sort()
	var decisions: Array=[]
	for id in ids:
		var actor: Dictionary=actors[id]
		actor.options.sort_custom(_rank)
		var selected: int=-1
		if not actor.options.is_empty() and actor.options[0].eligible: selected=int(actor.options[0].rival_id)
		decisions.append({"car_id":id,"baseline_rival":actor.baseline_rival,"selected_rival":selected,"intent":"observe_candidate" if selected>=0 else "hold","hold_score_milli":HOLD_SCORE,"options":actor.options,"motion_authorized":false,"sporting_ready":false})
	return {"schema":SCHEMA,"valid":true,"decisions":decisions,"motion_authorized":false,"sporting_ready":false}
