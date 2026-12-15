extends RefCounted
## Stage 36: passive laboratory abort proposal, not a steering command.
## Start on an existing candidate; taper only its offset from incumbent.
## Continuous rear clearance is required throughout the whole horizon.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const Choice=preload("res://scripts/experimental/race_maneuver_choice_034.gd")
const RETURN_M: float=40.0
const HORIZON: float=8.0

static func return_weight(distance: float) -> float:
	var u: float=clampf(distance/RETURN_M,0.0,1.0)
	return 1.0-u*u*u*(10.0+u*(-15.0+6.0*u))

# Only the fixed offensive pulse from Stage32 is used. The periodic refit
# is a new candidate, not an exact splice of the original cubic. It must
# independently pass the tube, C2, physical and initial-state audits.
static func return_curve(loop: Dictionary,incumbent: Dictionary,attack: Dictionary,start: float) -> Dictionary:
	if loop.is_empty() or incumbent.is_empty() or attack.is_empty() or not is_finite(start): return {}
	var lap: float=float(loop.length_m)
	if not is_finite(lap) or lap<=360.0: return {}
	var n: int=loop.points_m.size()
	var base: PackedFloat64Array=incumbent.get("offsets_m",PackedFloat64Array())
	var active: PackedFloat64Array=attack.get("offsets_m",PackedFloat64Array())
	if active.size()!=n or (not base.is_empty() and base.size()!=n): return {}
	var points: Array[Vector2]=[]
	var offsets: PackedFloat64Array=PackedFloat64Array()
	for i in range(n):
		var station: float=loop.stations_m[i]
		var original: float=0.0 if base.is_empty() else base[i]
		var delta: float=active[i]-original
		var distance: float=fposmod(station-start,lap)
		# The pulse must be absent around the antipodal cut. Preserve
		# the old upstream knot offsets, taper only forward support.
		if absf(distance-lap*0.5)<60.0 and absf(delta)>0.00000001: return {}
		var weight: float=return_weight(distance) if distance<lap*0.5 else 1.0
		var offset: float=original+delta*weight
		var frame: Dictionary=M.station_frame(loop,station,30.0)
		if frame.is_empty() or not is_finite(offset) or 1.0-float(frame.curvature)*offset<=0.0: return {}
		var p: Vector2=loop.points_m[i]
		var normal: Vector2=frame.normal
		points.append(p+normal*offset)
		offsets.append(offset)
	var curve: Dictionary=M.periodic_c2_centerline({"points_m":points,"stations_m":loop.stations_m,"length_m":lap})
	if curve.is_empty(): return {}
	curve["offsets_m"]=offsets
	return curve

static func rear_certificate(defender: Dictionary,attacker: Dictionary,ds: float,ats: float,horizon: float=HORIZON) -> Dictionary:
	if defender.is_empty() or attacker.is_empty() or not is_finite(ds) or not is_finite(ats) or not is_finite(horizon) or horizon<=0.0 or horizon>HORIZON: return {}
	var ta: float=M.station_clock_time(defender,ds)
	var tb: float=M.station_clock_time(attacker,ats)
	if not is_finite(ta) or not is_finite(tb): return {}
	var count: int=0
	var lo: float=0.0
	while lo<horizon-0.0000000001:
		var hi: float=minf(lo+0.1,horizon)
		if not M._rear_interval(defender,attacker,ta,tb,lo,hi):
			return {"certified":false,"intervals":count,"failed_from_s":lo,"horizon_s":horizon}
		count+=1
		lo=hi
	return {"certified":true,"intervals":count,"horizon_s":horizon}

static func _veto(prediction: Dictionary) -> bool:
	return not bool(prediction.get("accepted",false)) and str(prediction.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]

static func plan(loop: Dictionary,incumbent: Dictionary,center: float,side: int,gap: float,condition: String) -> Dictionary:
	var out: Dictionary={"status":"unresolved","motion_authorized":false,"sporting_ready":false,"continuation":{},"abort_prediction":{},"rear_proof":{},"same_defender":true}
	if not is_finite(center) or not is_finite(gap) or gap<8.0 or gap>60.0 or not side in [-1,1] or not condition in ["dry","wet"]: return out
	var start: float=center-30.0
	out["start_station_m"]=start
	out["return_end_station_m"]=start+RETURN_M
	out["condition"]=condition
	out["gap_m"]=gap
	var base_audit: Dictionary=M.evaluate_candidate_curve(loop,incumbent)
	if not bool(base_audit.get("accepted",false)) or not bool(base_audit.get("resolution_ready",false)): return out
	var attack: Dictionary=M.offensive_candidate(loop,incumbent,center,side)
	var audit: Dictionary=M.evaluate_candidate_curve(loop,attack)
	if not bool(audit.get("accepted",false)):
		if str(audit.get("reason",""))=="source_tube_width": out.status="geometric_veto"
		return out
	if not bool(audit.get("resolution_ready",false)): return out
	var baseline: Dictionary=M.timed_candidate(loop,incumbent,condition)
	var active: Dictionary=M.timed_candidate(loop,attack,condition)
	if baseline.is_empty() or active.is_empty(): return out
	var ds: float=start+gap
	out.continuation=M.predictive_duel(baseline,active,ds,start,HORIZON)
	if not bool(out.continuation.get("accepted",false)) and not _veto(out.continuation): return out
	if bool(out.continuation.get("accepted",false)) and str(out.continuation.get("outcome",""))=="projected_clearance":
		out.status="continue_projected"
		return out
	var old_pose: Dictionary=M.timed_pose(active,M.station_clock_time(active,start))
	var defender_pose: Dictionary=M.timed_pose(baseline,M.station_clock_time(baseline,ds))
	if old_pose.is_empty() or defender_pose.is_empty(): return out
	# No late lateral return if already alongside or not fully behind.
	if M._rear_projection(defender_pose,old_pose)<=0.0:
		out.status="not_behind"
		return out
	var curve: Dictionary=return_curve(loop,incumbent,attack,start)
	var return_audit: Dictionary=M.evaluate_candidate_curve(loop,curve)
	if not bool(return_audit.get("accepted",false)):
		if str(return_audit.get("reason",""))=="source_tube_width": out.status="geometric_veto"
		return out
	if not bool(return_audit.get("resolution_ready",false)): return out
	var returning: Dictionary=M.timed_candidate(loop,curve,condition)
	if returning.is_empty(): return out
	var clock_start: float=M.station_clock_time(returning,start)
	var new_pose: Dictionary=M.timed_pose(returning,clock_start)
	if new_pose.is_empty(): return out
	if not Choice._matched(old_pose,new_pose):
		out.status="initial_mismatch"
		return out
	out.abort_prediction=M.predictive_duel(baseline,returning,ds,start,HORIZON)
	if _veto(out.abort_prediction):
		out.status="safety_veto"
		return out
	if not bool(out.abort_prediction.get("accepted",false)) or float(out.abort_prediction.get("minimum_margin_lower_m",0.0))<=0.0: return out
	out.rear_proof=rear_certificate(baseline,returning,ds,start)
	if out.rear_proof.is_empty(): return out
	if not bool(out.rear_proof.certified):
		out.status="rear_not_certified"
		return out
	var ending: Dictionary=M.timed_pose(returning,clock_start+HORIZON)
	if ending.is_empty(): return out
	var final_station: float=float(ending.s)
	if final_station<start+RETURN_M or final_station>=start+float(loop.length_m)-120.0:
		out.status="return_not_completed"
		return out
	var incumbent_pose: Dictionary=M.timed_pose(baseline,M.station_clock_time(baseline,final_station))
	if incumbent_pose.is_empty(): return out
	# Return to line, not an artificial requirement to copy speed at end.
	var error_m: float=Vector2(float(ending.x)-float(incumbent_pose.x),float(ending.y)-float(incumbent_pose.y)).length()
	var tangent_error: float=maxf(absf(float(ending.tx)-float(incumbent_pose.tx)),absf(float(ending.ty)-float(incumbent_pose.ty)))
	out["return_error_m"]=error_m
	out["return_tangent_error"]=tangent_error
	if error_m>0.05 or tangent_error>0.001:
		out.status="return_not_completed"
		return out
	out.status="abort_certified"
	out["recommend_abort"]=true
	return out
