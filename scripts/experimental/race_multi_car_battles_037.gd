extends RefCounted
## Stage 37: synchronized finite laboratory roster, no runtime selection.
## Audit every unordered pair, including nonparticipants. No spatial
## pruning, early exit on first veto, teleport, or sporting command.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const Abort=preload("res://scripts/experimental/race_safe_abort_036.gd")
const Choice=preload("res://scripts/experimental/race_maneuver_choice_034.gd")
const HORIZON: float=8.0
const MAX_CARS: int=24

# Internal clocks must come from audited metric curves, not live lane
# coordinates. The caller supplies the complete laboratory roster.
static func certify(roster: Array,expected_ids: Array,horizon: float=HORIZON) -> Dictionary:
	var result: Dictionary={"status":"unresolved","pairs":[],"motion_authorized":false,"sporting_ready":false}
	if roster.size()<3 or roster.size()>MAX_CARS or roster.size()!=expected_ids.size() or not is_finite(horizon) or horizon<=0.0 or horizon>HORIZON: return result
	var cars: Dictionary={}
	var lap: float=-1.0
	var condition: String=""
	for entry in roster:
		if not entry is Dictionary or not entry.get("id",null) is int or not entry.get("clock",null) is Dictionary: return result
		var id: int=entry.id
		if id<0 or cars.has(id) or not expected_ids.has(id): return result
		var clock: Dictionary=entry.clock
		if clock.is_empty() or bool(clock.get("sporting_ready",true)): return result
		for key in ["lap_m","period_s","motion_upper_mps","turn_upper_radps"]:
			if not clock.has(key) or not is_finite(float(clock[key])) or float(clock[key])<0.0: return result
		var station: float=float(entry.get("station_m",INF))
		var length: float=float(clock.lap_m)
		if not is_finite(station) or length<=120.0 or float(clock.period_s)<=0.0 or float(clock.motion_upper_mps)<=0.0: return result
		if lap<0.0:
			lap=length
			condition=str(clock.get("condition",""))
		if absf(length-lap)>0.000001 or not condition in ["dry","wet"] or str(clock.get("condition",""))!=condition: return result
		cars[id]=entry
	var ids: Array=cars.keys()
	ids.sort()
	var safe_count: int=0
	var veto_count: int=0
	var unresolved_count: int=0
	for i in range(ids.size()):
		for j in range(i+1,ids.size()):
			var a: Dictionary=cars[ids[i]]
			var b: Dictionary=cars[ids[j]]
			var prediction: Dictionary=M.predictive_duel(a.clock,b.clock,float(a.station_m),float(b.station_m),horizon)
			var status: String="unresolved"
			if bool(prediction.get("accepted",false)):
				if not bool(prediction.get("sporting_ready",true)) and is_finite(float(prediction.get("minimum_margin_lower_m",INF))) and float(prediction.get("minimum_margin_lower_m",0.0))>0.0 and int(prediction.get("certified_intervals",0))>0 and absf(float(prediction.get("horizon_s",0.0))-horizon)<=0.000001:
					status="interval_certified"
			elif str(prediction.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
				status="safety_veto"
			match status:
				"interval_certified": safe_count+=1
				"safety_veto": veto_count+=1
				_: unresolved_count+=1
			result.pairs.append({"a_id":ids[i],"b_id":ids[j],"status":status,"prediction":prediction})
	result["car_count"]=ids.size()
	result["expected_pairs"]=ids.size()*(ids.size()-1)/2
	result["safe_pairs"]=safe_count
	result["veto_pairs"]=veto_count
	result["unresolved_pairs"]=unresolved_count
	result.status="unresolved" if unresolved_count>0 else ("roster_veto" if veto_count>0 else "roster_certified")
	return result

# An actual Stage36 return certificate is a prerequisite. Reconstruct
# exactly the same curves and stations; add one predeclared rear car
# at 25m behind the aborting car, on the unchanged incumbent clock.
# This is a synthetic third-car scenario, not a natural race encounter.
static func plan(loop: Dictionary,incumbent: Dictionary,center: float,side: int,gap: float,condition: String) -> Dictionary:
	var out: Dictionary={"status":"unresolved","motion_authorized":false,"sporting_ready":false,"abort":{},"baseline":{},"response":{},"same_bystander":true}
	var abort: Dictionary=Abort.plan(loop,incumbent,center,side,gap,condition)
	out.abort=abort
	if str(abort.status)=="unresolved": return out
	if str(abort.status)!="abort_certified":
		out.status="abort_prerequisite_veto"
		return out
	var start: float=float(abort.start_station_m)
	var active: Dictionary=M.offensive_candidate(loop,incumbent,center,side)
	var returning: Dictionary=Abort.return_curve(loop,incumbent,active,start)
	var base_clock: Dictionary=M.timed_candidate(loop,incumbent,condition)
	var active_clock: Dictionary=M.timed_candidate(loop,active,condition)
	var return_clock: Dictionary=M.timed_candidate(loop,returning,condition)
	if base_clock.is_empty() or active_clock.is_empty() or return_clock.is_empty(): return out
	var common: Array=[{"id":1,"station_m":start+gap,"clock":base_clock},{"id":3,"station_m":start-25.0,"clock":base_clock}]
	var baseline: Array=common.duplicate()
	baseline.append({"id":2,"station_m":start,"clock":active_clock})
	var response: Array=common.duplicate()
	response.append({"id":2,"station_m":start,"clock":return_clock})
	out.baseline=certify(baseline,[1,2,3])
	out.response=certify(response,[1,2,3])
	if str(out.baseline.status)=="unresolved" or str(out.response.status)=="unresolved": return out
	out.status="roster_certified" if str(out.response.status)=="roster_certified" else "roster_veto"
	# Baseline may be unsafe; never infer the baseline is safe from a
	# successful return, nor claim a real race abort is authorized.
	out["recommend_abort_in_model"]=out.status=="roster_certified"
	return out
