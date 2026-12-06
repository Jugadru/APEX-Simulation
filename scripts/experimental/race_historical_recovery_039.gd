extends RefCounted
## REV10: width-independent historical outline recovery for missing metric sources.
## The SVG is a schematic, scaled to declared lap length, NOT a metric survey.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
const CODES: Array=["MON","EUR","SIN","KOR","IND"]
const RESOLUTIONS: Array=[64,128,256]

static func validated_points(track: Dictionary,row: Dictionary,pinned: Dictionary,source: Dictionary) -> Array[Vector2]:
	var empty: Array[Vector2]=[]
	if track.get("code","") not in CODES or row.get("code","")!=track.code or pinned.get("code","")!=track.code:
		return empty
	if row.get("layout","")!=pinned.get("layout","") or str(pinned.get("layout","")).is_empty():
		return empty
	for key in ["source","commit","quality","license"]:
		if str(source.get(key,"")).is_empty() or row.get(key,"")!=source[key]:
			return empty
	if row.get("quality","")!="historical_svg_scaled_not_surveyed" or row.get("width_status","")!="unknown" or row.has("width_m"):
		return empty
	for key in ["direction_verified","timing_line_verified","historical_layout_verified","sporting_ready"]:
		if row.get(key,true)!=false:
			return empty
	if row.get("official_direction_metadata","")!=pinned.get("direction","") or row.get("turns",-1)!=pinned.get("turns",-2):
		return empty
	var declared: float=float(track.get("lap_km",0.0))*1000.0
	if not is_finite(declared) or declared<=0.0 or absf(float(row.get("declared_m",-1.0))-declared)>0.001 or absf(float(pinned.get("declared_m",-1.0))-declared)>0.001:
		return empty
	var values: Variant=row.get("points_m",null)
	if not values is Array or values.size()!=1024:
		return empty
	var points: Array[Vector2]=[]
	for pair in values:
		if not pair is Array or pair.size()!=2:
			return empty
		for v in pair:
			if not (v is int or v is float) or not is_finite(float(v)) or absf(float(v))>20000.0:
				return empty
		points.append(Vector2(float(pair[0]),float(pair[1])))
	var loop: Dictionary=M.station_loop(points)
	if loop.is_empty() or absf(float(loop.length_m)-declared)>0.02:
		return empty
	return points

static func shadow_track(track: Dictionary,points: Array[Vector2],count: int,layout: String) -> Dictionary:
	if track.get("code","") not in CODES or count not in RESOLUTIONS or layout.is_empty():
		return {}
	var loop: Dictionary=M.station_loop(points)
	if loop.is_empty():
		return {}
	var samples: Array[Vector2]=[]
	var low: Vector2=Vector2(INF,INF)
	var high: Vector2=Vector2(-INF,-INF)
	for i in range(count):
		var p: Vector2=M.station_point(loop,float(loop.length_m)*float(i)/float(count))
		if not p.is_finite():
			return {}
		samples.append(p)
		low=low.min(p)
		high=high.max(p)
	var span: Vector2=high-low
	if span.x<=0.0 or span.y<=0.0:
		return {}
	var scale: float=minf(594.0/float(span.x),486.0/float(span.y))
	var center: Vector2=(low+high)*0.5
	var shape: Array=[]
	for p in samples:
		shape.append([0.5+(float(p.x)-float(center.x))*scale/660.0,0.5+(float(p.y)-float(center.y))*scale/540.0])
	var out: Dictionary=track.duplicate(true)
	out.points=shape
	out.geometry_source_id=layout
	out.geometry_source="F1DB pinned historical outline shadow"
	out.geometry_quality="historical_svg_scaled_not_surveyed"
	out["shadow_only"]=true
	out["sporting_ready"]=false
	return out

# Comparison is against the SAME outline used to construct candidates.
# It measures representation loss, not independent geometric accuracy.
static func compare(track: Dictionary,row: Dictionary,pinned: Dictionary,source: Dictionary) -> Dictionary:
	var out: Dictionary={"status":"invalid","candidates":[],"sporting_ready":false,"motion_authorized":false,"metric_reference_available":false,"width_status":"unknown"}
	var points: Array[Vector2]=validated_points(track,row,pinned,source)
	if points.is_empty():
		return out
	var old: Dictionary=M.build_centerline(track)
	if old.is_empty():
		return out
	var fit: Dictionary=M.alignment(old.points_m,points,256)
	if fit.is_empty():
		return out
	out["legacy_normalized_rms"]=fit.best.normalized_rms
	out["code"]=track.code
	out["layout"]=row.layout
	for count in RESOLUTIONS:
		var shadow: Dictionary=shadow_track(track,points,count,str(row.layout))
		if shadow.is_empty():
			return out
		var model: Dictionary=M.build_centerline(shadow)
		if model.is_empty():
			return out
		var aligned: Dictionary=M.alignment(model.points_m,points,256)
		if aligned.is_empty():
			return out
		var shape: Dictionary=Space.profile(shadow)
		out.candidates.append({"count":count,"normalized_rms":aligned.best.normalized_rms,"normalized_max":aligned.best.normalized_max,"runtime_length_units":shape.length,"width_status":"unknown","metric_reference_available":false,"sporting_ready":false,"motion_authorized":false})
	out.status="compared"
	return out
