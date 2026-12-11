extends RefCounted
## Stage 32: metric-space adaptive candidate generator.
## The caller must supply a station in the EXACT source metric loop.
## No conversion from schematic runtime progress, no steering command,
## no moving-car clearance certification or selected sporting maneuver.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")

static func target_context(loop: Dictionary,station: float,speed: float) -> Dictionary:
	if loop.is_empty() or not is_finite(station) or not is_finite(speed) or speed<0.0 or speed>120.0: return {}
	var lap: float=float(loop.length_m)
	if not is_finite(lap) or lap<=360.0: return {}
	# Pulse begins 60m before centre; never intentionally put its
	# nonzero source-knot support behind the observed station.
	var reach: float=clampf(speed*3.0,60.0,180.0)
	var best: float=-1.0
	var center: float=station+60.0
	var signed_k: float=0.0
	for i in range(int(floor((reach-60.0)/10.0))+1):
		var s: float=station+60.0+10.0*float(i)
		var frame: Dictionary=M.station_frame(loop,s,30.0)
		if frame.is_empty(): return {}
		var k: float=float(frame.curvature)
		if absf(k)>best+0.000000001:
			best=absf(k)
			center=s
			signed_k=k
	return {"station_m":station,"speed_mps":speed,"reach_m":reach,"target_station_m":center,"target_distance_m":center-station,"supported_curvature_per_m":signed_k}

static func plan(loop: Dictionary,incumbent: Dictionary,station: float,observation: Dictionary,condition: String) -> Dictionary:
	if not bool(observation.get("opportunity",false)) or bool(observation.get("sporting_ready",true)) or not condition in ["dry","wet"] or incumbent.is_empty(): return {}
	var gap: float=float(observation.get("center_gap_m",INF))
	var closing: float=float(observation.get("closing_mps",0.0))
	if not is_finite(gap) or gap<8.0 or gap>60.0 or not is_finite(closing) or closing<0.5 or (gap-8.0)/closing>8.0: return {}
	var context: Dictionary=target_context(loop,station,float(observation.get("observed_speed_mps",INF)))
	if context.is_empty(): return {}
	var arms: Array=[]
	for side in [-1,1]:
		var audit: Dictionary=M.evaluate_offensive_candidate(loop,incumbent,float(context.target_station_m),side)
		var row: Dictionary={"side":side,"accepted":bool(audit.get("accepted",false)),"resolution_ready":bool(audit.get("resolution_ready",false)),"reason":str(audit.get("reason",""))}
		if bool(row.accepted):
			row["levels"]=audit.levels
			row["condition_time_s"]=float(audit.levels[1][condition+"_s"])
		arms.append(row)
	# Report the finite audited family, not a selected attack. Whole-lap
	# times are diagnostics, not local maneuver scores.
	return {"valid":true,"context":context,"condition":condition,"arms":arms,"same_station_only":true,"motion_authorized":false,"sporting_ready":false}
