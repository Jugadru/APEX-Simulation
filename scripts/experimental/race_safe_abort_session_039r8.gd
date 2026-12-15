extends "res://scripts/experimental/race_adaptive_defense_session_039r7.gd"
## Eager update on accepted observations; read cadence does not change state.
## One diagnostic episode per driver; no arbitration or execution of maneuvers.
const Lifecycle=preload("res://scripts/experimental/race_intent_lifecycle_039r8.gd")
var _episodes: Dictionary={}
var _inputs: Dictionary={}

func begin(session: Object,epoch: String,stride: int=5) -> Dictionary:
	var result: Dictionary=super.begin(session,epoch,stride)
	if result.ok:
		for car in _history[-1].cars:
			_episodes[car.id]=Lifecycle.initial(_tick)
	return result

static func _index_rows(rows: Array) -> Dictionary:
	var out: Dictionary={}
	for row in rows: out[row.car_id]=row
	return out

static func _proposal(attack: Dictionary,defense: Dictionary) -> Dictionary:
	var a: bool=attack.get("intent")=="observe_candidate"
	var b: bool=defense.get("intent")=="consider_early_defense"
	var out: Dictionary={"kind":"","rival_id":-1,"ready":false,"continuation_compatible":false,"reason":"loss_of_evidence"}
	if a and b:
		out.reason="conflicting_intents"
	elif a or b:
		out.kind="attack" if a else "defense"
		out.rival_id=int(attack.selected_rival) if a else int(defense.nearest_id)
		out.reason="unavailable_plan"
	return out

static func _gate(proposal: Dictionary,replan: Dictionary) -> Dictionary:
	var out: Dictionary=proposal.duplicate(true)
	if out.kind.is_empty(): return out
	var name: String="gain" if out.kind=="attack" else "neutral"
	for cmp in replan.get("comparisons",[]):
		if cmp.name!=name or not cmp.comparable: continue
		if not cmp.fresh_within_latest_proxy_limits:
			out.reason="proxy_limit_veto"
		elif cmp.fresh_screen.status=="veto":
			out.reason="forecast_veto"
		elif cmp.fresh_screen.status!="no_sampled_veto":
			out.reason="unknown_forecast"
		else:
			out.ready=true
			out.reason="qualified"
			out.continuation_compatible=cmp.splice_compatible and cmp.fixed_within_latest_proxy_limits and cmp.fixed_screen.status=="no_sampled_veto"
		return out
	return out

func sample(session: Object,epoch: String) -> Dictionary:
	var result: Dictionary=super.sample(session,epoch)
	if not result.ok: return result
	var attack: Dictionary=utility_view()
	var defense: Dictionary=defense_view()
	var aa: Dictionary=_index_rows(attack.get("decisions",[]))
	var dd: Dictionary=_index_rows(defense.get("drivers",[]))
	var proposals: Dictionary={}
	var needed: bool=false
	for id in _episodes:
		var p: Dictionary=_proposal(aa.get(id,{}),dd.get(id,{}))
		if not attack.valid or not defense.valid:
			p={"kind":"","rival_id":-1,"ready":false,"continuation_compatible":false,"reason":"invalid_context"}
		proposals[id]=p
		if not p.kind.is_empty(): needed=true
	var rr: Dictionary={}
	if needed:
		var replan: Dictionary=replan_view()
		if replan.valid: rr=_index_rows(replan.drivers)
	_inputs={}
	for id in _episodes:
		var input_row: Dictionary=_gate(proposals[id],rr.get(id,{}))
		_inputs[id]=input_row
		var advanced: Dictionary=Lifecycle.advance(_episodes[id],_tick,_stride,input_row)
		_episodes[id]=advanced.state
	return result

func abort_view() -> Dictionary:
	var drivers: Array=[]
	for id in _episodes:
		var row: Dictionary=_episodes[id].duplicate(true)
		row["car_id"]=id
		row["input"]=_inputs.get(id,{}).duplicate(true)
		drivers.append(row)
	return {"valid":not _key.is_empty(),"epoch":_key,"last_tick":_tick,"drivers":drivers,"geometry_status":"blocked_unverified_metric_pose","lateral_coverage":false,"motion_authorized":false,"sporting_ready":false}
