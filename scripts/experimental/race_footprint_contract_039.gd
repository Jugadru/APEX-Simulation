extends RefCounted
## Stage39 REV1: explicit footprint units and independent per-body
## rectangle support. A visual AABB is not a measured metric footprint.
## No runtime motion, lane conversion or automatic geometry activation.
const CarModel=preload("res://scripts/car_model_3d.gd")

static func _walk(node: Node3D,relative: Transform3D,acc: Dictionary) -> void:
	if str(node.name) in ["FocusDisc","PlayerRing","NumberTag"]: return
	var local: Transform3D=relative*node.transform
	if node is MeshInstance3D and node.mesh!=null:
		var bounds: AABB=node.mesh.get_aabb()
		acc.meshes=int(acc.meshes)+1
		for i in range(8):
			var p: Vector3=local*bounds.get_endpoint(i)
			acc.minimum=Vector3(minf(acc.minimum.x,p.x),minf(acc.minimum.y,p.y),minf(acc.minimum.z,p.z))
			acc.maximum=Vector3(maxf(acc.maximum.x,p.x),maxf(acc.maximum.y,p.y),maxf(acc.maximum.z,p.z))
	for child in node.get_children():
		if child is Node3D: _walk(child,local,acc)

static func measure(model: Node3D) -> Dictionary:
	if model==null: return {}
	var acc: Dictionary={"minimum":Vector3(INF,INF,INF),"maximum":Vector3(-INF,-INF,-INF),"meshes":0}
	_walk(model,Transform3D.IDENTITY,acc)
	if int(acc.meshes)<=0 or not acc.minimum.is_finite() or not acc.maximum.is_finite(): return {}
	var size: Vector3=acc.maximum-acc.minimum
	if size.x<=0.0 or size.y<=0.0 or size.z<=0.0: return {}
	return {"width_units":size.x,"height_units":size.y,"length_units":size.z,"half_width_units":maxf(absf(acc.minimum.x),absf(acc.maximum.x)),"half_length_units":maxf(absf(acc.minimum.z),absf(acc.maximum.z)),"mesh_count":acc.meshes,"unit":"presentation_world_unit","metric_calibrated":false,"sporting_ready":false}

# Explicit test-only body construction. A caller cannot pass a visual
# measurement into a metre-domain clearance calculation. Provenance is
# mandatory; this contract never certifies a real asset or a survey.
static func laboratory_body(length_m: float,width_m: float,provenance: String) -> Dictionary:
	if not is_finite(length_m) or not is_finite(width_m) or length_m<=0.0 or width_m<=0.0 or provenance.strip_edges().is_empty(): return {}
	return {"length_m":length_m,"width_m":width_m,"unit":"laboratory_m","provenance":provenance,"sporting_ready":false}

static func _valid_body(body: Dictionary) -> bool:
	if str(body.get("unit",""))!="laboratory_m" or bool(body.get("sporting_ready",true)) or str(body.get("provenance","")).strip_edges().is_empty(): return false
	for key in ["length_m","width_m"]:
		var v: Variant=body.get(key,null)
		if not (v is float or v is int) or not is_finite(float(v)) or float(v)<=0.0: return false
	return true

static func _valid_pose(p: Dictionary) -> bool:
	for key in ["x","y","tx","ty"]:
		var v: Variant=p.get(key,null)
		if not (v is float or v is int) or not is_finite(float(v)): return false
	return absf(float(p.tx)*float(p.tx)+float(p.ty)*float(p.ty)-1.0)<=0.000001

static func _support(p: Dictionary,body: Dictionary,ax: float,ay: float) -> float:
	return 0.5*float(body.length_m)*absf(float(p.tx)*ax+float(p.ty)*ay)+0.5*float(body.width_m)*absf(-float(p.ty)*ax+float(p.tx)*ay)

# Generalized instantaneous SAT separation only. Nonpositive is a veto,
# not necessarily a collision. Continuous certificate is a later task.
static func margin(a: Dictionary,b: Dictionary,body_a: Dictionary,body_b: Dictionary,gap_m: float=0.5) -> float:
	if not _valid_body(body_a) or not _valid_body(body_b) or not _valid_pose(a) or not _valid_pose(b) or not is_finite(gap_m) or gap_m<0.0: return -INF
	var dx: float=float(b.x)-float(a.x)
	var dy: float=float(b.y)-float(a.y)
	var best: float=-INF
	for p in [a,b]:
		for axis in [[float(p.tx),float(p.ty)],[-float(p.ty),float(p.tx)]]:
			var ax: float=axis[0]
			var ay: float=axis[1]
			best=maxf(best,absf(dx*ax+dy*ay)-_support(a,body_a,ax,ay)-_support(b,body_b,ax,ay)-gap_m)
	return best
