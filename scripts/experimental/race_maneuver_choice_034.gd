extends RefCounted
## Stage 34: experimental choice on a common metric defender clock.
## No runtime mapping or actuation; waiting is not a collision certificate.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const Adaptive=preload("res://scripts/experimental/race_adaptive_lines_032.gd")
const Judgement=preload("res://scripts/experimental/race_driver_judgement_033.gd")
const Observer=preload("res://scripts/experimental/race_opportunity_observer.gd")
const KINDS=["inside","outside","switchback"]
const HORIZON: float=8.0

static func _matched(reference: Dictionary, pose: Dictionary) -> bool:
	if reference.is_empty() or pose.is_empty(): return false
	# Small comparison tolerances, NOT sporting tolerances. Same defender
	# clock and station exactly; attacker initial position, heading and
	# speed must be comparable before any ranking is allowed.
	return Vector2(float(reference.x)-float(pose.x),float(reference.y)-float(pose.y)).length()<=0.05 and absf(float(reference.speed_mps)-float(pose.speed_mps))<=0.05 and absf(float(reference.tx)-float(pose.tx))<=0.001 and absf(float(reference.ty)-float(pose.ty))<=0.001

static func classify(prediction: Dictionary,kind: String,gap: float) -> String:
	if not kind in KINDS or prediction.is_empty(): return "unresolved"
	if not bool(prediction.get("accepted",false)):
		if str(prediction.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]: return "safety_veto"
		return "unresolved"
	if bool(prediction.get("sporting_ready",true)): return "unresolved"
	for key in ["minimum_margin_lower_m","initial_relative_m","final_relative_m","forward_body_clearance_m","horizon_s","certified_intervals"]:
		if not prediction.has(key) or not is_finite(float(prediction[key])): return "unresolved"
	if float(prediction.minimum_margin_lower_m)<=0.0 or float(prediction.certified_intervals)<1.0 or absf(float(prediction.horizon_s)-HORIZON)>0.000001 or absf(float(prediction.initial_relative_m)+gap)>0.000001: return "unresolved"
	var witness: Dictionary=prediction.get("switchback" if kind=="switchback" else kind+"_witness",{})
	if witness.is_empty() or bool(witness.get("sporting_ready",true)): return "unresolved"
	if not bool(witness.get("completed",false)): return "safe_no_completion"
	if str(prediction.get("outcome",""))!="projected_clearance" or float(prediction.initial_relative_m)>-5.5 or float(prediction.final_relative_m)<5.5 or float(prediction.forward_body_clearance_m)<=0.0: return "unresolved"
	if kind=="switchback":
		if not bool(witness.get("cross_behind",false)) or not bool(witness.get("exit_overlap",false)): return "unresolved"
	else:
		if not bool(witness.get(kind+"_overlap",false)) or bool(witness.get("other_overlap",true)): return "unresolved"
	return "completed"

# Internal reduction; only plan() creates results from the actual audits.
# No score from whole-lap time or personality can override a veto.
static func choose(ready: bool,arms: Array,gap: float) -> Dictionary:
	var answer: Dictionary={"choice":"wait","reason":"no_certified_completion","motion_authorized":false,"sporting_ready":false}
	if not ready:
		answer.reason="driver_wait"
		return answer
	if not is_finite(gap) or gap<8.0 or gap>60.0 or arms.size()!=3:
		answer.reason="incomplete_family"
		return answer
	var seen: Dictionary={}
	var best: float=-INF
	for arm in arms:
		var kind: String=str(arm.get("kind",""))
		if not kind in KINDS or seen.has(kind):
			answer.reason="incomplete_family"
			answer.choice="wait"
			return answer
		seen[kind]=true
		var status: String=str(arm.get("status",""))
		if status in ["geometric_veto","initial_mismatch"]: continue
		var computed: String=classify(arm.get("prediction",{}),kind,gap)
		if status!=computed or computed=="unresolved":
			answer.reason="unresolved_candidate"
			answer.choice="wait"
			return answer
		if computed!="completed": continue
		var clearance: float=float(arm.prediction.forward_body_clearance_m)
		if clearance>best or (clearance==best and kind<str(answer.choice)):
			best=clearance
			answer.choice=kind
			answer.reason="certified_projected_completion"
	return answer

static func plan(loop: Dictionary,incumbent: Dictionary,station: float,frames: Array,car_id: int,condition: String) -> Dictionary:
	if frames.size()<2 or frames.size()>Judgement.MAX_FRAMES or not condition in ["dry","wet"]: return {}
	var judgement: Dictionary=Judgement.assess(frames)
	if not bool(judgement.get("valid",false)): return {}
	var driver: Dictionary={}
	for result in judgement.judgements:
		if int(result.car_id)==car_id: driver=result
	if driver.is_empty(): return {}
	if not bool(driver.planning_ready): return {"decision":choose(false,[],0.0),"arms":[],"sporting_ready":false}
	var observations: Dictionary=Observer.observe(frames[-2],frames[-1])
	var observation: Dictionary={}
	for item in observations.get("observations",[]):
		if int(item.car_id)==car_id: observation=item
	if observation.is_empty() or int(observation.rival_id)!=int(driver.rival_id): return {}
	var context: Dictionary=Adaptive.target_context(loop,station,float(observation.get("observed_speed_mps",INF)))
	if context.is_empty(): return {}
	var target: float=float(context.target_station_m)
	var gap: float=float(observation.center_gap_m)
	var inside: int=1 if float(context.supported_curvature_per_m)>0.0 else -1
	if absf(float(context.supported_curvature_per_m))<=0.0000001: return {}
	var base_audit: Dictionary=M.evaluate_candidate_curve(loop,incumbent)
	if not bool(base_audit.get("accepted",false)) or not bool(base_audit.get("resolution_ready",false)): return {}
	var clock: Dictionary=M.timed_candidate(loop,incumbent,condition)
	if clock.is_empty(): return {}
	var initial: Dictionary=M.timed_pose(clock,M.station_clock_time(clock,station))
	if initial.is_empty(): return {}
	var arms: Array=[]
	for kind in KINDS:
		var side: int=inside if kind=="inside" else -inside
		var curve: Dictionary=M.switchback_curve(loop,incumbent,target,-inside) if kind=="switchback" else M.offensive_candidate(loop,incumbent,target,side)
		var audit: Dictionary=M.evaluate_candidate_curve(loop,curve)
		var status: String="unresolved"
		var prediction: Dictionary={}
		if not bool(audit.get("accepted",false)):
			if str(audit.get("reason",""))=="source_tube_width": status="geometric_veto"
		elif bool(audit.get("resolution_ready",false)):
			var corridor_ok: bool=true
			if kind!="switchback":
				var corridor: Dictionary=M.attack_corridor_audit(loop,incumbent,curve,target,side,2.5)
				corridor_ok=bool(corridor.get("accepted",false))
				if not corridor_ok and not corridor.is_empty(): status="geometric_veto"
			if corridor_ok:
				var attacker: Dictionary=M.timed_candidate(loop,curve,condition)
				if not attacker.is_empty():
					var pose: Dictionary=M.timed_pose(attacker,M.station_clock_time(attacker,station))
					if not pose.is_empty():
						if not _matched(initial,pose):
							status="initial_mismatch"
						else:
							if kind=="inside": prediction=M.inside_prediction(clock,attacker,target,inside,station+gap,gap,HORIZON)
							elif kind=="outside": prediction=M.outside_prediction(clock,attacker,target,inside,station+gap,gap,HORIZON)
							else: prediction=M.switchback_prediction_at(clock,attacker,target,inside,station+gap,gap,HORIZON)
							status=classify(prediction,kind,gap)
		arms.append({"kind":kind,"status":status,"prediction":prediction})
	return {"decision":choose(true,arms,gap),"arms":arms,"context":context,"gap_m":gap,"condition":condition,"common_defender":true,"metric_only":true,"sporting_ready":false}
