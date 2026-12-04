extends RefCounted
## REV8: compose measured-asset hypotheses and all previous laboratory gates
## on actual pinned source chords. Local scripted traffic, not a race engine.
const R=preload("res://scripts/experimental/race_metric_circuit_039.gd")
const A=preload("res://scripts/experimental/race_asset_calibration_039.gd")
const CASES: Array=["small_pair","large_pair","mixed_pair","small_triple","third_intrusion","outside_corridor"]
const SAMPLES_PER_TRACK: int=16

# Explicitly generated hypotheses, never historical dimensional evidence.
static func asset_hypotheses() -> Dictionary:
	var m: Dictionary=A.measure_neutral()
	if m.is_empty():
		return {}
	var fits: Array=[]
	for scale in [0.8,1.0]:
		var t: Dictionary={"unit":"laboratory_m","kind":"synthetic_anchor_hypothesis","provenance":"REV8 generated consistency fixture"}
		for k in A.ANCHORS:
			t[k]={"value_m":float(m[k])*float(scale),"tolerance_m":0.001}
		var fit: Dictionary=A.fit_hypothesis(m,t)
		if not bool(fit.certified):
			return {}
		fits.append(fit)
	return {"small":fits[0].body,"large":fits[1].body,"metric_calibrated":false,"sporting_ready":false}

static func chord_frame(ref: Dictionary,index: int) -> Dictionary:
	if not R._valid_reference(ref):
		return {}
	var loop: Dictionary=ref.loop
	var n: int=loop.points_m.size()
	if index<0 or index>=n:
		return {}
	var j: int=(index+1)%n
	var a: Vector2=loop.points_m[index]
	var b: Vector2=loop.points_m[j]
	var dx: float=float(b.x)-float(a.x)
	var dy: float=float(b.y)-float(a.y)
	var length: float=sqrt(dx*dx+dy*dy)
	if not is_finite(length) or length<=0.000001:
		return {}
	var width: float=INF
	for k in [index,j]:
		for side in ["left","right"]:
			width=minf(width,float(loop.edges.knots[k][side]))
	if not is_finite(width) or width<=0.0:
		return {}
	return {"x":float(a.x),"y":float(a.y),"dx":dx,"dy":dy,"nx":-dy/length,"ny":dx/length,"yaw":atan2(dy,dx),"width":width,"length":length}

# All centres travel over exactly the same source chord at the same speed.
# Offsets are synthetic, not inferred racing lanes. No nearest-point search.
static func chord_car(ref: Dictionary,index: int,id: String,body: Dictionary,offset: float) -> Dictionary:
	var f: Dictionary=chord_frame(ref,index)
	if f.is_empty():
		return {}
	var x: Array=[]
	var y: Array=[]
	var yaw: Array=[]
	for k in range(4):
		var u: float=float(k)/3.0
		x.append(float(f.x)+float(f.dx)*u+float(f.nx)*offset)
		y.append(float(f.y)+float(f.dy)*u+float(f.ny)*offset)
		yaw.append(float(f.yaw))
	return {"id":id,"body":body.duplicate(true),"segments":[{"start_ms":0,"end_ms":1000,"source_edge_index":index,"curve":{"x":x,"y":y,"yaw_rad":yaw,"unit":"laboratory_m","source_ref":ref.source_ref,"provenance":"REV8 source-chord traffic fixture"}}],"limits":{"unit":"laboratory_si","provenance":"REV8 synthetic limits","min_speed_mps":0.001,"max_speed_mps":100.0,"max_accel_mps2":30.0,"max_yaw_rate_radps":1.5,"max_yaw_accel_radps2":4.0,"max_slip_rad":0.3}}

static func fixture(ref: Dictionary,index: int,bodies: Dictionary,kind: String) -> Dictionary:
	var f: Dictionary=chord_frame(ref,index)
	if f.is_empty() or not bodies.has_all(["small","large"]) or kind not in CASES:
		return {}
	var offsets: Array=[]
	var sizes: Array=[]
	match kind:
		"small_pair":
			offsets=[-1.5,1.5]
			sizes=["small","small"]
		"large_pair":
			offsets=[-1.5,1.5]
			sizes=["large","large"]
		"mixed_pair":
			offsets=[-1.5,1.5]
			sizes=["small","large"]
		"small_triple":
			offsets=[-3.0,0.0,3.0]
			sizes=["small","small","small"]
		"third_intrusion":
			offsets=[-3.0,0.0,0.0]
			sizes=["small","small","small"]
		"outside_corridor":
			offsets=[-1.5,float(f.width)+10.0]
			sizes=["small","small"]
	var ids: Array=[]
	var roster: Array=[]
	for i in range(offsets.size()):
		var id: String="C%02d"%i
		ids.append(id)
		roster.append(chord_car(ref,index,id,bodies[sizes[i]],float(offsets[i])))
	return {"ids":ids,"roster":roster,"offsets":offsets,"frame":f}

# Map every gate result into an explicit category; unknown results are
# unresolved and must not be counted as normal safety vetoes.
static func classify(report: Dictionary) -> String:
	if bool(report.get("motion_authorized",true)) or bool(report.get("sporting_ready",true)):
		return "unresolved"
	if bool(report.get("certified",false)) and report.get("reason","")=="all_declared_pieces_and_physical_gate":
		return "contained"
	if report.get("reason","")=="capsule_margin_veto":
		return "corridor_veto"
	if report.get("reason","")=="physical_gate":
		var p: Dictionary=report.physical
		if p.reason=="clearance_gate" and p.clearance.reason=="sampled_margin_veto":
			return "pair_veto"
		if p.reason=="sampled_kinematic_veto":
			return "kinematic_veto"
	return "unresolved"

static func run_case(ref: Dictionary,index: int,bodies: Dictionary,kind: String) -> Dictionary:
	var f: Dictionary=fixture(ref,index,bodies,kind)
	if f.is_empty():
		return {"category":"unresolved","report":{}}
	var report: Dictionary=R.audit_roster(ref,f.roster,f.ids,0,1000)
	return {"category":classify(report),"report":report}

static func sample_indices(n: int) -> Array:
	var out: Array=[]
	if n<SAMPLES_PER_TRACK:
		return out
	# Deterministic uniform source-index selection, not selected by success.
	for i in range(SAMPLES_PER_TRACK):
		out.append(int(floor(float(i)*float(n)/float(SAMPLES_PER_TRACK))))
	return out
