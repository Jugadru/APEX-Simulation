extends RefCounted
## Stage39 REV6.1: source-native planar capsule containment, research only.
## Source widths are estimates; capsule is a defined laboratory model,
## NOT a surveyed road polygon or proof of actual track boundaries.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
const Q=preload("res://scripts/experimental/race_curved_footprint_039.gd")
const C=preload("res://scripts/experimental/race_continuous_footprint_039.gd")
const T=preload("res://scripts/experimental/race_timed_footprint_039.gd")
const P=preload("res://scripts/experimental/race_physical_trajectory_039.gd")

static func load_metric_reference(csv: String,declared_m: float,provenance: String) -> Dictionary:
	var source: Dictionary=M.import_metric_csv(csv,declared_m,provenance)
	if source.is_empty():
		return {}
	var loop: Dictionary=M.station_loop(source.points_m,source.edges)
	if loop.is_empty():
		return {}
	return {"loop":loop,"source_ref":provenance,"width_status":source.width_status,"declared_length_m":declared_m,"source_length_m":source.length_m,"historical_layout_verified":false,"sporting_ready":false}

static func _valid_reference(ref: Dictionary) -> bool:
	if str(ref.get("source_ref","")).strip_edges().is_empty() or ref.get("width_status","")!="satellite_estimate_unverified" or bool(ref.get("sporting_ready",true)) or not ref.get("loop",null) is Dictionary:
		return false
	var loop: Dictionary=ref.loop
	return loop.has_all(["points_m","edges","stations_m","length_m"]) and loop.points_m is Array and loop.points_m.size()>=4 and loop.edges is Dictionary and loop.edges.has("knots") and loop.edges.knots.size()==loop.points_m.size()

static func _result(status: String,reason: String,lower: float,index: int) -> Dictionary:
	return {"status":status,"reason":reason,"certified":status=="contained","minimum_slack_m":lower,"source_edge_index":index,"motion_authorized":false,"sporting_ready":false,"model":"estimated_symmetric_chord_capsule"}

# The capsule is the Minkowski sum of the source chord and a disk with
# radius min(left/right at both ends). The corresponding cubic chord
# has controls at 0,1/3,2/3,1 of the chord. The difference curve is in
# its control hull: max norm bounds all centre deviations. Adding the
# rectangle circumradius covers EVERY yaw and corner continuously.
# The symmetric model intentionally discards extra asymmetric width.
static func audit_piece(ref: Dictionary,curve: Dictionary,body: Dictionary,index: int,edge_m: float=0.5) -> Dictionary:
	var invalid: Dictionary=_result("invalid","input_contract",-INF,index)
	if not _valid_reference(ref) or not Q._valid_curve(curve) or not F._valid_body(body) or curve.get("source_ref","")!=ref.source_ref:
		return invalid
	if not is_finite(edge_m) or edge_m<0.0 or edge_m>C.MAX_LAB_MAGNITUDE_M or float(body.length_m)>C.MAX_LAB_MAGNITUDE_M or float(body.width_m)>C.MAX_LAB_MAGNITUDE_M:
		return invalid
	var loop: Dictionary=ref.loop
	var n: int=loop.points_m.size()
	if index<0 or index>=n:
		return invalid
	var j: int=(index+1)%n
	if not loop.points_m[index] is Vector2 or not loop.points_m[j] is Vector2 or not loop.edges.knots[index] is Dictionary or not loop.edges.knots[j] is Dictionary:
		return invalid
	var a: Vector2=loop.points_m[index]
	var b: Vector2=loop.points_m[j]
	if not a.is_finite() or not b.is_finite() or a==b:
		return invalid
	var width: float=INF
	for k in [index,j]:
		for side in ["left","right"]:
			var v: Variant=loop.edges.knots[k].get(side,null)
			if not (v is float or v is int) or not is_finite(float(v)) or float(v)<=0.0:
				return invalid
			width=minf(width,float(v))
	var radius: float=0.5*sqrt(float(body.length_m)*float(body.length_m)+float(body.width_m)*float(body.width_m))
	var distance: float=0.0
	var scale: float=1.0+absf(float(a.x))+absf(float(a.y))+absf(float(b.x))+absf(float(b.y))+radius+width+edge_m
	for i in range(4):
		var u: float=float(i)/3.0
		var dx: float=float(curve.x[i])-float(a.x)-(float(b.x)-float(a.x))*u
		var dy: float=float(curve.y[i])-float(a.y)-(float(b.y)-float(a.y))*u
		distance=maxf(distance,sqrt(dx*dx+dy*dy))
		scale+=absf(float(curve.x[i]))+absf(float(curve.y[i]))
	# Reserve for arithmetic on the stored source coordinates, NOT source
	# survey uncertainty. Upstream Vector2 precision is not recovered.
	var slack: float=width-edge_m-radius-distance-0.00001-0.000000000001*scale
	if not is_finite(slack):
		return invalid
	return _result("contained" if slack>C.CLEARANCE_EPS_M else "uncertified","control_hull_capsule" if slack>C.CLEARANCE_EPS_M else "capsule_margin_veto",slack,index)

# Convert the stored source C2 spline into the explicit laboratory curve
# format. Constant yaw is immaterial to circumcircle containment only;
# these are NOT dynamically timed or heading-certified lap trajectories.
static func _source_curve(ref: Dictionary,c: Dictionary) -> Dictionary:
	var x: Array=[]
	var y: Array=[]
	for p in c.control:
		x.append(float(c.origin.x)+float(p.x))
		y.append(float(c.origin.y)+float(p.y))
	return {"x":x,"y":y,"yaw_rad":[0.0,0.0,0.0,0.0],"unit":"laboratory_m","provenance":"stored source C2 centreline","source_ref":ref.source_ref}

static func audit_reference_lap(ref: Dictionary,body: Dictionary,edge_m: float=0.5) -> Dictionary:
	var out: Dictionary={"status":"invalid","count":0,"contained":0,"vetoes":0,"minimum_slack_m":-INF,"worst_edge":-1,"sporting_ready":false,"motion_authorized":false}
	if not _valid_reference(ref) or not F._valid_body(body):
		return out
	var spline: Dictionary=M.periodic_c2_centerline(ref.loop)
	if spline.is_empty():
		return out
	var minimum: float=INF
	for i in range(spline.curves.size()):
		var verdict: Dictionary=audit_piece(ref,_source_curve(ref,spline.curves[i]),body,i,edge_m)
		if verdict.status=="invalid":
			return out
		out.count+=1
		if bool(verdict.certified):
			out.contained+=1
		else:
			out.vetoes+=1
		if float(verdict.minimum_slack_m)<minimum:
			minimum=float(verdict.minimum_slack_m)
			out.worst_edge=i
	out.minimum_slack_m=minimum
	out.status="contained" if out.vetoes==0 else "uncertified"
	return out

# Compose the REV5 gate with source-native containment. Each timed piece
# declares its source edge and reference. Consecutive pieces must retain
# the same edge or advance one in source order; no claim this is racing
# direction, timing-line registration or elevation topology.
static func audit_roster(ref: Dictionary,roster: Array,ids: Array,start_ms: int,end_ms: int,gap_m: float=0.5,edge_m: float=0.5) -> Dictionary:
	var out: Dictionary={"status":"uncertified","certified":false,"reason":"reference_contract","pieces_completed":0,"veto_id":"","sporting_ready":false,"motion_authorized":false}
	if not _valid_reference(ref):
		return out
	var physical: Dictionary=P.audit_roster(roster,ids,start_ms,end_ms,gap_m)
	out["physical"]=physical
	if not bool(physical.certified):
		out.reason="physical_gate"
		return out
	var minimum: float=INF
	var n: int=ref.loop.points_m.size()
	var sorted: Array=ids.duplicate()
	sorted.sort()
	for id in sorted:
		for car in roster:
			if car.id!=id:
				continue
			var previous: int=-1
			for s in car.segments:
				out.veto_id=id
				var idx: Variant=s.get("source_edge_index",null)
				if not idx is int or idx<0 or idx>=n or (previous>=0 and idx!=previous and idx!=(previous+1)%n):
					out.reason="source_edge_sequence"
					return out
				var verdict: Dictionary=audit_piece(ref,s.curve,car.body,idx,edge_m)
				if not bool(verdict.certified):
					out.reason=verdict.reason
					out["edge_veto"]=verdict
					return out
				previous=idx
				minimum=minf(minimum,float(verdict.minimum_slack_m))
				out.pieces_completed+=1
	out.status="contained"
	out.certified=true
	out.reason="all_declared_pieces_and_physical_gate"
	out.veto_id=""
	out["minimum_slack_m"]=minimum
	return out
