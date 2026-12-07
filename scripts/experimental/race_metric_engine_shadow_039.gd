extends RefCounted
## REV14: read-only adapter for consecutive authentic RaceEngine snapshots.
## No calls into the engine, no commands, no real metric pose/actuation.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const S=preload("res://scripts/experimental/race_station_registration_039.gd")
const L=preload("res://scripts/experimental/race_lateral_calibration_039.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
const MISSING: Array=["MON","EUR","SIN","KOR","IND"]

static func _num(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))

# Source provenance and actual bytes are the caller/CI responsibility.
# The source and registration are retained only in a private copied context.
static func prepare(track: Dictionary,source: Dictionary,bodies: Dictionary) -> Dictionary:
	var code: String=str(track.get("code",""))
	if code.is_empty() or not _num(track.get("lap_km",null)) or float(track.lap_km)<=0.0:
		return {}
	var out: Dictionary={"code":code,"declared_m":float(track.lap_km)*1000.0,"status":"missing_reference","sporting_ready":false,"motion_authorized":false}
	if source.is_empty():
		return out if code in MISSING else {}
	if code in MISSING or source.get("width_status","")!="satellite_estimate_unverified" or not _num(source.get("declared_length_m",null)) or absf(float(source.declared_length_m)-float(out.declared_m))>0.001 or not bodies.has_all(["small","large"]):
		return {}
	if not F._valid_body(bodies.small) or not F._valid_body(bodies.large):
		return {}
	var legacy: Dictionary=M.build_centerline(track)
	if legacy.is_empty():
		return {}
	var aligned: Dictionary=M.alignment(legacy.points_m,source.points_m,256)
	if aligned.is_empty():
		return {}
	var reg: Dictionary=S.from_shape_fit(float(source.length_m),aligned.best)
	if reg.is_empty():
		return {}
	var hypotheses: Array=[]
	for polarity in [-1,1]:
		for scale in [0.8,1.0]:
			for size in ["small","large"]:
				hypotheses.append({"key":"%s/%s/%s"%[polarity,scale,size],"cal":L.hypothesis(scale,polarity),"body":bodies[size].duplicate(true)})
	out.status="hypothesis_ready"
	out["source"]=source.duplicate(true)
	out["reg"]=reg
	out["hypotheses"]=hypotheses
	return out

static func _index(frame: Dictionary) -> Dictionary:
	var out: Dictionary={}
	if not frame.get("cars",null) is Array or frame.cars.size()!=24:
		return {}
	for c in frame.cars:
		if not c is Dictionary or not c.get("id",null) is int or int(c.id)<0 or out.has(c.id) or not _num(c.get("progress",null)) or not _num(c.get("race_lane",null)) or not _num(c.get("pit_left",null)):
			return {}
		out[c.id]=c
	return out

static func _eligible(c: Dictionary) -> bool:
	return not bool(c.get("finished",false)) and not bool(c.get("disqualified",false)) and not bool(c.get("pit_request",false)) and float(c.pit_left)<=0.0 and float(c.progress)>=0.0

static func observe(ctx: Dictionary,previous: Dictionary,current: Dictionary,expected_ids: Array) -> Dictionary:
	var out: Dictionary={"status":"invalid","rows":[],"eligible":0,"inactive":0,"missing":0,"static_cases":0,"static_vetoes":0,"sporting_ready":false,"motion_authorized":false}
	if ctx.get("sporting_ready",true)!=false or ctx.get("motion_authorized",true)!=false or ctx.get("status","") not in ["hypothesis_ready","missing_reference"]:
		return out
	if not previous.get("track",null) is Dictionary or not current.get("track",null) is Dictionary or previous.track!=current.track or current.track.get("code","")!=ctx.get("code","") or not _num(current.track.get("lap_km",null)) or absf(float(current.track.lap_km)*1000.0-float(ctx.get("declared_m",-1.0)))>0.001:
		return out
	if not _num(previous.get("time",null)) or not _num(current.get("time",null)) or previous.get("profile","")!=current.get("profile","") or not previous.get("running",false) or not current.get("running",false) or previous.get("finished",true) or current.get("finished",true):
		return out
	var dt: float=float(current.time)-float(previous.time)
	if absf(dt-0.2)>0.000001 or expected_ids.size()!=24:
		return out
	var before: Dictionary=_index(previous)
	var after: Dictionary=_index(current)
	if before.size()!=24 or after.size()!=24:
		return out
	var ids: Array=expected_ids.duplicate()
	ids.sort()
	var seen: Dictionary={}
	for id in ids:
		if not id is int or seen.has(id) or not before.has(id) or not after.has(id):
			return out
		seen[id]=true
	# Every ID gets exactly one row; inactive and missing are not passes.
	for id in ids:
		var a: Dictionary=before[id]
		var c: Dictionary=after[id]
		var row: Dictionary={"id":id,"status":"inactive","static_cases":0,"static_vetoes":0,"sporting_ready":false,"motion_authorized":false}
		if not _eligible(a) or not _eligible(c):
			out.inactive+=1
		else:
			out.eligible+=1
			if ctx.status=="missing_reference":
				row.status="missing_reference"
				out.missing+=1
			else:
				var s0: float=S.station(ctx.reg,float(a.progress))
				var s1: float=S.station(ctx.reg,float(c.progress))
				var widths: Vector2=S.oriented_widths(ctx.reg,ctx.source,float(c.progress))
				if not is_finite(s0) or not is_finite(s1) or not widths.is_finite():
					return out
				row.status="observed_static"
				row["station_before_m"]=s0
				row["station_after_m"]=s1
				row["lane_units"]=float(c.race_lane)
				row["results"]=[]
				for item in ctx.hypotheses:
					var verdict: Dictionary=L.audit_offset(item.cal,float(c.race_lane),widths,item.body)
					if verdict.status not in ["static_contained","static_veto"]:
						return out
					row.results.append({"key":item.key,"status":verdict.status,"margin_m":verdict.margin_m})
					row.static_cases+=1
					if not verdict.contained:
						row.static_vetoes+=1
				out.static_cases+=row.static_cases
				out.static_vetoes+=row.static_vetoes
		out.rows.append(row)
	out.status="observed"
	return out
