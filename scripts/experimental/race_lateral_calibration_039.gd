extends RefCounted
## REV13: synthetic lateral scale interval, static aligned cross section.
## No real lane calibration, continuous swept clearance or runtime control.
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
const GUARD: float=0.0001
const MAX_LANE: float=2.95

static func _num(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))

# Each synthetic anchor supplies a signed legacy offset and a signed
# oriented source offset with absolute uncertainty. Both sides required.
# Positive oriented source offset is left. Polarity is explicit.
static func fit(anchors: Array,polarity: int,provenance: String) -> Dictionary:
	if polarity not in [-1,1] or provenance.strip_edges().is_empty() or anchors.size()<2 or anchors.size()>32:
		return {}
	var lo: float=0.0
	var hi: float=INF
	var positive: bool=false
	var negative: bool=false
	for a in anchors:
		if not a is Dictionary or not _num(a.get("lane_units",null)) or not _num(a.get("offset_m",null)) or not _num(a.get("tolerance_m",null)):
			return {}
		var lane: float=float(a.lane_units)
		var signed: float=float(a.offset_m)*float(polarity)
		var tol: float=float(a.tolerance_m)
		if absf(lane)<=0.000001 or absf(lane)>MAX_LANE or lane*signed<=0.0 or tol<=0.0 or tol>=absf(signed):
			return {}
		positive=positive or lane>0.0
		negative=negative or lane<0.0
		lo=maxf(lo,(absf(signed)-tol)/absf(lane))
		hi=minf(hi,(absf(signed)+tol)/absf(lane))
	if not positive or not negative or not is_finite(hi) or lo<=0.0 or lo>hi or hi>100.0:
		return {}
	return {"unit":"synthetic_lateral_m_per_unit","polarity":polarity,"scale_min":lo,"scale_max":hi,"provenance":provenance,"anchors":anchors.duplicate(true),"metric_calibrated":false,"sporting_ready":false,"motion_authorized":false}

static func _valid(cal: Dictionary) -> bool:
	if cal.get("unit","")!="synthetic_lateral_m_per_unit" or not cal.get("polarity",null) is int or not cal.get("anchors",null) is Array or not cal.get("provenance",null) is String:
		return false
	return fit(cal.anchors,int(cal.polarity),cal.provenance)==cal

# Conservative over the entire admitted scale interval, not just midpoint.
# Static aligned vehicle width only; no yaw, path derivatives or continuity.
# Oriented widths are from a caller-provided laboratory cross section.
static func audit_offset(cal: Dictionary,lane: float,widths: Vector2,body: Dictionary,edge_m: float=0.5) -> Dictionary:
	var out: Dictionary={"status":"invalid","contained":false,"metric_calibrated":false,"sporting_ready":false,"motion_authorized":false}
	if not _valid(cal) or not F._valid_body(body) or not is_finite(lane) or absf(lane)>MAX_LANE or not widths.is_finite() or widths.x<=0.0 or widths.y<=0.0 or widths.x>1000.0 or widths.y>1000.0 or not is_finite(edge_m) or edge_m<0.0 or edge_m>1000.0 or float(body.width_m)>1000.0:
		return out
	var a: float=lane*float(cal.polarity)*float(cal.scale_min)
	var b: float=lane*float(cal.polarity)*float(cal.scale_max)
	var lower: float=minf(a,b)
	var upper: float=maxf(a,b)
	var pad: float=float(body.width_m)*0.5+edge_m
	var margin: float=minf(float(widths.x)-upper-pad,float(widths.y)+lower-pad)-GUARD
	out["offset_min_m"]=lower
	out["offset_max_m"]=upper
	out["margin_m"]=margin
	out.contained=margin>0.0
	out.status="static_contained" if out.contained else "static_veto"
	return out

static func hypothesis(scale: float,polarity: int) -> Dictionary:
	return fit([{"lane_units":-2.0,"offset_m":-2.0*scale*float(polarity),"tolerance_m":0.001},{"lane_units":2.0,"offset_m":2.0*scale*float(polarity),"tolerance_m":0.001}],polarity,"generated symmetric scale anchors, not physical measurements")
