extends RefCounted
## Stage39 REV9: isolated Brazil identity migration experiment.
## Never writes season data, changes the running track or authorizes motion.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const G=preload("res://scripts/experimental/race_sporting_gate_039.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
const RESOLUTIONS: Array=[64,128,256]
const EXPECTED_ID: String="br-1940"

# Preserve aspect in the schematic renderer after its 660x540 expansion.
# Uniform resampling by source station is deliberate, not a verified
# timing anchor. Do not normalize X and Y independently.
static func shadow_track(legacy: Dictionary,geo: Dictionary,count: int) -> Dictionary:
	if legacy.get("code","")!="BRA" or legacy.get("geometry_source_id","")!="br-1977" or geo.get("source_id","")!=EXPECTED_ID or geo.get("location","")!="São Paulo" or count not in RESOLUTIONS:
		return {}
	if not geo.has("points_m") or absf(float(geo.get("declared_length_m",-1.0))-float(legacy.get("lap_km",0.0))*1000.0)>0.001:
		return {}
	var loop: Dictionary=M.station_loop(geo.points_m)
	if loop.is_empty():
		return {}
	var points: Array[Vector2]=[]
	var low: Vector2=Vector2(INF,INF)
	var high: Vector2=Vector2(-INF,-INF)
	for i in range(count):
		var p: Vector2=M.station_point(loop,float(loop.length_m)*float(i)/float(count))
		if not p.is_finite():
			return {}
		points.append(p)
		low=low.min(p)
		high=high.max(p)
	var span: Vector2=high-low
	if span.x<=0.0 or span.y<=0.0:
		return {}
	var scale: float=minf(594.0/float(span.x),486.0/float(span.y))
	var center: Vector2=(low+high)*0.5
	var schematic: Array=[]
	for p in points:
		schematic.append([0.5+(float(p.x)-float(center.x))*scale/660.0,0.5+(float(p.y)-float(center.y))*scale/540.0])
	var out: Dictionary=legacy.duplicate(true)
	out.points=schematic
	out.geometry_source_id=EXPECTED_ID
	out.geometry_source=geo.source
	out.geometry_quality="shadow_geographic_candidate_unverified"
	out["shadow_only"]=true
	out["sporting_ready"]=false
	return out

static func compare(legacy: Dictionary,geo: Dictionary,metric: Dictionary) -> Dictionary:
	var out: Dictionary={"status":"invalid","candidates":[],"motion_authorized":false,"sporting_ready":false}
	if metric.is_empty() or geo.is_empty() or not metric.has("points_m"):
		return out
	var old: Dictionary=G.audit(legacy,metric)
	if old.get("status","")!="blocked" or not old.has("registration"):
		return out
	out["legacy"]=old
	for count in RESOLUTIONS:
		var shadow: Dictionary=shadow_track(legacy,geo,count)
		if shadow.is_empty():
			return out
		var audit: Dictionary=G.audit(shadow,metric)
		if audit.get("status","")!="blocked" or not audit.has("registration"):
			return out
		var lane_old: Dictionary=Space.profile(legacy)
		var lane_new: Dictionary=Space.profile(shadow)
		var max_lane_delta: float=0.0
		var sum_lane_delta: float=0.0
		for i in range(256):
			var fraction: float=float(i)/256.0
			var delta: float=absf(Space.lane_limit(legacy,fraction,lane_old)-Space.lane_limit(shadow,fraction,lane_new))
			max_lane_delta=maxf(max_lane_delta,delta)
			sum_lane_delta+=delta
		out.candidates.append({"count":count,"source_id":shadow.geometry_source_id,"rms_m":audit.registration.sampled_rms_residual_m,"max_m":audit.registration.sampled_max_residual_m,"runtime_length_units":audit.runtime_length_units,"max_same_fraction_lane_delta_units":max_lane_delta,"mean_same_fraction_lane_delta_units":sum_lane_delta/256.0,"sporting_ready":false,"motion_authorized":false})
	out.status="compared"
	return out
