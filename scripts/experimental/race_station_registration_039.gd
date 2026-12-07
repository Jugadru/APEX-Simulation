extends RefCounted
## REV11: periodic station registration contract; no official timing event.
## An explicit origin hypothesis is mandatory. Shape fit never proves timing.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const MAX_LAPS: float=10000.0

static func _number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))

# Anchors are [normalized progress, travelled source metres], both
# increasing in racing-order hypothesis, independent of source traversal.
# Endpoints must be exactly [0,0] and [1,lap]. No extrapolated knots.
static func build(lap: float,origin: float,direction: int,anchors: Array,provenance: String) -> Dictionary:
	if not is_finite(lap) or lap<=0.0 or lap>100000.0 or not is_finite(origin) or origin<0.0 or origin>=lap or direction not in [-1,1] or provenance.strip_edges().is_empty() or anchors.size()<2 or anchors.size()>128:
		return {}
	var pp: float=-1.0
	var ss: float=-1.0
	for a in anchors:
		if not a is Array or a.size()!=2 or not _number(a[0]) or not _number(a[1]):
			return {}
		var p: float=float(a[0])
		var s: float=float(a[1])
		if p<0.0 or p>1.0 or s<0.0 or s>lap or p<=pp or s<=ss:
			return {}
		pp=p
		ss=s
	if float(anchors[0][0])!=0.0 or float(anchors[0][1])!=0.0 or pp!=1.0 or ss!=lap:
		return {}
	return {"lap_m":lap,"origin_m":origin,"direction":direction,"anchors":anchors.duplicate(true),"provenance":provenance,"unit":"laboratory_station_m","timing_line_verified":false,"direction_verified":false,"sporting_ready":false,"motion_authorized":false}

static func _validated(reg: Dictionary) -> bool:
	if reg.get("unit","")!="laboratory_station_m" or not _number(reg.get("lap_m",null)) or not _number(reg.get("origin_m",null)) or not reg.get("direction",null) is int or not reg.get("anchors",null) is Array or not reg.get("provenance",null) is String:
		return false
	for k in ["timing_line_verified","direction_verified","sporting_ready","motion_authorized"]:
		if reg.get(k,true)!=false:
			return false
	return not build(float(reg.lap_m),float(reg.origin_m),int(reg.direction),reg.anchors,reg.provenance).is_empty()

static func _interp(anchors: Array,v: float,from: int) -> float:
	var to: int=1-from
	for i in range(1,anchors.size()):
		if v<=float(anchors[i][from]):
			var a: Array=anchors[i-1]
			var b: Array=anchors[i]
			return lerpf(float(a[to]),float(b[to]),(v-float(a[from]))/(float(b[from])-float(a[from])))
	return INF

# Keep an unwrapped coordinate so crossing a lap seam cannot silently
# lose a lap count or choose another branch at a geometric crossing.
static func station(reg: Dictionary,progress: float) -> float:
	if not _validated(reg) or not is_finite(progress) or absf(progress)>MAX_LAPS:
		return INF
	var whole: float=floor(progress)
	var travelled: float=whole*float(reg.lap_m)+_interp(reg.anchors,progress-whole,0)
	return float(reg.origin_m)+float(reg.direction)*travelled

static func progress_at(reg: Dictionary,unwrapped_station: float) -> float:
	if not _validated(reg) or not is_finite(unwrapped_station):
		return INF
	var lap: float=float(reg.lap_m)
	var travelled: float=(unwrapped_station-float(reg.origin_m))*float(reg.direction)
	if absf(travelled/lap)>MAX_LAPS+0.000000001:
		return INF
	var whole: float=floor(travelled/lap)
	var local: float=clampf(travelled-whole*lap,0.0,lap)
	return whole+_interp(reg.anchors,local,1)

# Count hypothetical forward crossings on (before,after]. Starting exactly
# at a seam is not another crossing. No timestamps or sporting lap events.
static func crossing_count(reg: Dictionary,before: float,after: float) -> int:
	if not _validated(reg) or not is_finite(before) or not is_finite(after) or absf(before)>MAX_LAPS or absf(after)>MAX_LAPS or after<before:
		return -1
	return int(floor(after)-floor(before))

# Source order defines left/right; reverse traversal swaps both.
# No mapping from legacy race_lane to metres is inferred here.
static func oriented_widths(reg: Dictionary,source: Dictionary,progress: float) -> Vector2:
	var s: float=station(reg,progress)
	if not is_finite(s) or not _number(source.get("length_m",null)) or absf(float(source.length_m)-float(reg.lap_m))>0.000001 or not source.get("edges",null) is Dictionary or source.edges.is_empty():
		return Vector2(-INF,-INF)
	var widths: Vector2=M.edges_at(source.edges,s)
	return Vector2(widths.y,widths.x) if int(reg.direction)==-1 else widths

# A coarse cyclic fit supplies a diagnostic origin only, never official
# timing. It is kept explicitly distinct from multi-anchor hypotheses.
static func from_shape_fit(lap: float,fit: Dictionary) -> Dictionary:
	if not _number(fit.get("source_start_fraction",null)) or not fit.get("reversed",null) is bool:
		return {}
	var fraction: float=float(fit.source_start_fraction)
	if fraction<0.0 or fraction>=1.0:
		return {}
	return build(lap,fraction*lap,-1 if bool(fit.reversed) else 1,[[0.0,0.0],[1.0,lap]],"cyclic shape-fit hypothesis; timing and direction unverified")
