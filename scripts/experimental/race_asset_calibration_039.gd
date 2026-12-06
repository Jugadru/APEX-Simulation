extends RefCounted
## REV7: original procedural model, neutral geometry and bounded animation.
## Explicit laboratory anchor hypotheses ONLY. No real-vehicle calibration.
const Model=preload("res://scripts/car_model_3d.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
const ANCHORS: Array=["wheelbase","front_track","rear_track"]
const GUARD: float=0.0001

# Collect each mesh AABB corner in the chosen neutral ancestor frame.
# No visible-state filtering: hidden pit wheels remain part of the body.
static func _corners(node: Node3D,parent: Transform3D,out: Array) -> int:
	var local: Transform3D=parent*node.transform
	var count: int=0
	if node is MeshInstance3D and node.mesh!=null:
		count+=1
		var box: AABB=node.mesh.get_aabb()
		for i in range(8):
			out.append(local*box.get_endpoint(i))
	for child in node.get_children():
		if child is Node3D:
			count+=_corners(child,local,out)
	return count

static func _axis_upper(acc: Dictionary,x: float,z: float) -> void:
	acc.half_width=maxf(float(acc.half_width),x)
	acc.half_length=maxf(float(acc.half_length),z)

# Create fresh neutral geometry, independent of runtime and visual scale.
# Axes: local X lateral, Z longitudinal; root is the rectangle origin.
static func measure_neutral() -> Dictionary:
	var model: Node3D=Model.new("#ffffff","",1)
	var out: Dictionary=_measure(model)
	model.free()
	return out

static func _measure(model: Node3D) -> Dictionary:
	var raw: Dictionary=F.measure(model)
	if raw.is_empty():
		return {}
	var fl: Node3D=model.get_node_or_null("FrontLeft")
	var fr: Node3D=model.get_node_or_null("FrontRight")
	var rl: Node3D=model.get_node_or_null("RearLeft")
	var rr: Node3D=model.get_node_or_null("RearRight")
	var chassis: Node3D=model.get_node_or_null("ChassisVisual")
	var flap: Node3D=model.get_node_or_null("ChassisVisual/DRSHinge")
	if fl==null or fr==null or rl==null or rr==null or chassis==null or flap==null:
		return {}
	if fl.position.z!=fr.position.z or rl.position.z!=rr.position.z or fl.position.y!=fr.position.y or rl.position.y!=rr.position.y:
		return {}
	var ext: Dictionary={"half_width":0.0,"half_length":0.0}
	var meshes: int=0
	var points: Array=[]
	for child in chassis.get_children():
		if child is Node3D and child!=flap:
			meshes+=_corners(child,chassis.transform,points)
	# Rotation displacement <= radius * angle, for sequential pitch/roll.
	# Chassis vertical vibration does not change horizontal coordinates.
	for point in points:
		var p: Vector3=point
		var motion: float=p.length()*(0.0225+0.0297)
		_axis_upper(ext,absf(p.x)+motion,absf(p.z)+motion)
	points=[]
	meshes+=_corners(flap,chassis.transform,points)
	var hinge: Vector3=chassis.transform*flap.position
	for point in points:
		var p: Vector3=point
		var motion: float=p.length()*(0.0225+0.0297)+p.distance_to(hinge)*0.48
		_axis_upper(ext,absf(p.x)+motion,absf(p.z)+motion)
	for pivot in [fl,fr,rl,rr]:
		var spin: Node3D=pivot.get_node_or_null("WheelSpin")
		if spin==null or spin.transform!=Transform3D.IDENTITY or pivot.basis!=Basis.IDENTITY:
			return {}
		points=[]
		for child in spin.get_children():
			if child is Node3D:
				meshes+=_corners(child,Transform3D.IDENTITY,points)
		var steering: float=0.27 if pivot==fl or pivot==fr else 0.0
		var sine: float=sin(steering)
		# Full spin about X preserves X and radial YZ extent. Steering
		# then rotates about Y; use triangle bounds for the full interval.
		for point in points:
			var p: Vector3=point
			var radial: float=sqrt(float(p.y)*float(p.y)+float(p.z)*float(p.z))
			_axis_upper(ext,absf(pivot.position.x)+absf(p.x)+radial*sine,absf(pivot.position.z)+radial+absf(p.x)*sine)
	if meshes!=int(raw.mesh_count):
		return {}
	return {"unit":"presentation_world_unit","raw":raw,"mesh_count":meshes,"wheelbase":absf(float(rl.position.z)-float(fl.position.z)),"front_track":absf(float(fr.position.x)-float(fl.position.x)),"rear_track":absf(float(rr.position.x)-float(rl.position.x)),"half_width":float(ext.half_width)+GUARD,"half_length":float(ext.half_length)+GUARD,"model_id":"procedural_formula_2012","metric_calibrated":false,"sporting_ready":false}

# Intersect independent anchor scale intervals. A positive result means
# the supplied synthetic target intervals admit a common uniform scale.
# It is not evidence of historical dimensions. Upper scale ensures the
# laboratory footprint contains every scale admitted by those anchors.
static func fit_hypothesis(measured: Dictionary,targets: Dictionary) -> Dictionary:
	var out: Dictionary={"status":"invalid","certified":false,"metric_calibrated":false,"sporting_ready":false,"motion_authorized":false}
	if measured.get("unit","")!="presentation_world_unit" or measured.get("model_id","")!="procedural_formula_2012" or targets.get("unit","")!="laboratory_m" or targets.get("kind","")!="synthetic_anchor_hypothesis" or str(targets.get("provenance","")).strip_edges().is_empty():
		return out
	for k in ANCHORS+["half_width","half_length"]:
		var v: Variant=measured.get(k,null)
		if not (v is float or v is int) or not is_finite(float(v)) or float(v)<=GUARD:
			return out
	var lo: float=0.0
	var hi: float=INF
	for key in ANCHORS:
		var anchor: Variant=targets.get(key,null)
		if not anchor is Dictionary:
			return out
		var value: Variant=anchor.get("value_m",null)
		var tolerance: Variant=anchor.get("tolerance_m",null)
		if not (value is float or value is int) or not (tolerance is float or tolerance is int):
			return out
		var v: float=float(value)
		var tol: float=float(tolerance)
		if not is_finite(v) or not is_finite(tol) or v<=0.0 or tol<=0.0 or tol>=v:
			return out
		var m: float=float(measured[key])
		lo=maxf(lo,(v-tol)/(m+GUARD))
		hi=minf(hi,(v+tol)/(m-GUARD))
	if lo>hi:
		out.status="incompatible_anchors"
		return out
	if not is_finite(hi) or lo<=0.0 or hi>100.0:
		return out
	var body: Dictionary=F.laboratory_body(2.0*float(measured.half_length)*hi+GUARD,2.0*float(measured.half_width)*hi+GUARD,"REV7 synthetic anchor upper envelope: "+str(targets.provenance))
	if body.is_empty():
		return out
	out.status="laboratory_hypothesis"
	out.certified=true
	out["scale_min_m_per_unit"]=lo
	out["scale_max_m_per_unit"]=hi
	out["body"]=body
	return out
