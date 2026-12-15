extends RefCounted
## Stage 35: one early defensive proposal against a frozen attacker.
## Existing fictional defensive traits. No reactive blocking, pace
## bonus, commands, sporting state, or claim of multi-car clearance.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const Observer=preload("res://scripts/experimental/race_opportunity_observer.gd")
const Adaptive=preload("res://scripts/experimental/race_adaptive_lines_032.gd")
const Choice=preload("res://scripts/experimental/race_maneuver_choice_034.gd")
const Grip=preload("res://scripts/core/race_defense_grip_06688.gd")

static func policy(defender: Dictionary,gap: float,weather: Dictionary,attacker_id: int,previous: Dictionary={}) -> Dictionary:
	var out: Dictionary={"propose":false,"reason":"invalid_defense_context","motion_authorized":false,"sporting_ready":false}
	if attacker_id<0 or int(defender.get("id",-1))<0 or int(defender.id)==attacker_id or not is_finite(gap) or gap<0.0: return out
	for key in ["defense_aggression","spatial_awareness","wear"]:
		if not defender.has(key) or not (defender[key] is float or defender[key] is int) or not is_finite(float(defender[key])) or float(defender[key])<0.0 or float(defender[key])>100.0: return out
	if not weather.has("wetness_factor") or not (weather.wetness_factor is float or weather.wetness_factor is int) or not is_finite(float(weather.wetness_factor)) or float(weather.wetness_factor)<0.0 or float(weather.wetness_factor)>1.0: return out
	# Caller retains this laboratory commitment for the current episode;
	# even a changed rival cannot cause a second move before episode reset.
	if not previous.is_empty():
		if not bool(previous.get("move_committed",false)) or int(previous.get("defender_id",-1))!=int(defender.id) or int(previous.get("attacker_id",-1))<0: return out
		out.reason="hold_established_line"
		return out
	var evaluation: Dictionary=Grip.evaluate(defender,gap,weather)
	out["evaluation"]=evaluation
	out.reason="outside_early_window" if not bool(evaluation.early_window) else "defensive_caution"
	if bool(evaluation.early_move):
		out.propose=true
		out.reason="consider_one_early_move"
	return out

static func _prediction_status(prediction: Dictionary,gap: float) -> String:
	if prediction.is_empty(): return "unresolved"
	if not bool(prediction.get("accepted",false)):
		return "safety_veto" if str(prediction.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"] else "unresolved"
	for key in ["minimum_margin_lower_m","initial_relative_m","final_relative_m","horizon_s","certified_intervals"]:
		if not prediction.has(key) or not is_finite(float(prediction[key])): return "unresolved"
	if bool(prediction.get("sporting_ready",true)) or float(prediction.minimum_margin_lower_m)<=0.0 or absf(float(prediction.initial_relative_m)+gap)>0.000001 or absf(float(prediction.horizon_s)-8.0)>0.000001 or float(prediction.certified_intervals)<1.0: return "unresolved"
	return "interval_certified"

# Candidate is derived from actual Stage30 observations on supplied
# snapshots, but metric station and periodic clocks are laboratory inputs.
# Attacker clock is identical in both comparisons; no optimizing its path
# after seeing the defender. Waiting is not a safety certificate.
static func plan(loop: Dictionary,incumbent: Dictionary,station: float,previous_frame: Dictionary,current_frame: Dictionary,attacker_id: int,condition: String,commitment: Dictionary={}) -> Dictionary:
	var result: Dictionary={"status":"unresolved","motion_authorized":false,"sporting_ready":false,"same_attacker":true,"response":{},"baseline":{}}
	if not condition in ["dry","wet"]: return result
	var observed: Dictionary=Observer.observe(previous_frame,current_frame)
	if not bool(observed.get("valid",false)): return result
	var opportunity: Dictionary={}
	for item in observed.observations:
		if int(item.car_id)==attacker_id: opportunity=item
	if not bool(opportunity.get("opportunity",false)):
		result.status="no_observed_threat"
		return result
	var defender_id: int=int(opportunity.rival_id)
	var defender: Dictionary={}
	for car in current_frame.cars:
		if int(car.id)==defender_id: defender=car
	if defender.is_empty() or not current_frame.get("weather",null) is Dictionary: return result
	var gap: float=float(opportunity.center_gap_m)
	var judgement: Dictionary=policy(defender,gap,current_frame.weather,attacker_id,commitment)
	result["policy"]=judgement
	if not bool(judgement.propose):
		result.status="hold_line" if str(judgement.reason)!="invalid_defense_context" else "unresolved"
		return result
	var context: Dictionary=Adaptive.target_context(loop,station,float(opportunity.observed_speed_mps))
	if context.is_empty(): return result
	result["context"]=context
	result["gap_m"]=gap
	result["condition"]=condition
	var center: float=float(context.target_station_m)
	var curvature: float=float(context.supported_curvature_per_m)
	if absf(curvature)<=0.0000001:
		result.status="hold_line"
		return result
	var side: int=1 if curvature>0.0 else -1
	var base_audit: Dictionary=M.evaluate_candidate_curve(loop,incumbent)
	if not bool(base_audit.get("accepted",false)) or not bool(base_audit.get("resolution_ready",false)): return result
	var clock: Dictionary=M.timed_candidate(loop,incumbent,condition)
	if clock.is_empty(): return result
	var response_curve: Dictionary=M.offensive_candidate(loop,incumbent,center,side,1.375)
	var audit: Dictionary=M.evaluate_candidate_curve(loop,response_curve)
	if not bool(audit.get("accepted",false)):
		if str(audit.get("reason",""))=="source_tube_width": result.status="geometric_veto"
		return result
	if not bool(audit.get("resolution_ready",false)): return result
	var response_clock: Dictionary=M.timed_candidate(loop,response_curve,condition)
	if response_clock.is_empty(): return result
	var defender_station: float=station+gap
	var base_pose: Dictionary=M.timed_pose(clock,M.station_clock_time(clock,defender_station))
	var response_pose: Dictionary=M.timed_pose(response_clock,M.station_clock_time(response_clock,defender_station))
	if base_pose.is_empty() or response_pose.is_empty(): return result
	if not Choice._matched(base_pose,response_pose):
		result.status="initial_mismatch"
		return result
	result.baseline=M.predictive_duel(clock,clock,defender_station,station,8.0)
	result.response=M.predictive_duel(response_clock,clock,defender_station,station,8.0)
	var a: String=_prediction_status(result.baseline,gap)
	var b: String=_prediction_status(result.response,gap)
	if a=="unresolved" or b=="unresolved": return result
	if b=="safety_veto":
		result.status="safety_veto"
		return result
	if a!="interval_certified":
		result.status="baseline_veto"
		return result
	# Matched safe comparisons only. Positive gain means attacker ends
	# farther behind than in the unchanged-line baseline.
	var gain: float=float(result.baseline.final_relative_m)-float(result.response.final_relative_m)
	result["defender_gain_m"]=gain
	result.status="matched_improved" if gain>0.000001 else ("matched_worsened" if gain< -0.000001 else "matched_equal")
	# Even a gain is just a metric research proposal, never a command.
	result["recommend_early_defense"]=gain>0.000001
	return result
