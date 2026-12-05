extends RefCounted
## REV12: planar source chord intersection inventory, not road topology.
## Unverified altitude must never suppress a planar conflict.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const GUARD: float=0.000000001

static func _num(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))

# Source segment identity is preserved, including the closing segment.
# Adjacent chords share an expected vertex and are not tested here.
# Endpoint contacts and near-parallel overlapping boxes are unresolved.
static func audit_chords(points: Array) -> Dictionary:
	var out: Dictionary={"status":"invalid","edges":0,"pairs":0,"crossings":[],"ambiguous":[],"elevation_verified":false,"sporting_ready":false,"motion_authorized":false}
	var n: int=points.size()
	if n<4 or n>4096:
		return out
	for p in points:
		if not p is Vector2 or not p.is_finite() or absf(float(p.x))>100000.0 or absf(float(p.y))>100000.0:
			return out
	var loop: Dictionary=M.station_loop(points)
	if loop.is_empty():
		return out
	var xs: PackedFloat64Array=PackedFloat64Array()
	var ys: PackedFloat64Array=PackedFloat64Array()
	var dx: PackedFloat64Array=PackedFloat64Array()
	var dy: PackedFloat64Array=PackedFloat64Array()
	var lo_x: PackedFloat64Array=PackedFloat64Array()
	var hi_x: PackedFloat64Array=PackedFloat64Array()
	var lo_y: PackedFloat64Array=PackedFloat64Array()
	var hi_y: PackedFloat64Array=PackedFloat64Array()
	for i in range(n):
		var a: Vector2=points[i]
		var b: Vector2=points[(i+1)%n]
		xs.append(float(a.x))
		ys.append(float(a.y))
		dx.append(float(b.x)-float(a.x))
		dy.append(float(b.y)-float(a.y))
		lo_x.append(minf(float(a.x),float(b.x)))
		hi_x.append(maxf(float(a.x),float(b.x)))
		lo_y.append(minf(float(a.y),float(b.y)))
		hi_y.append(maxf(float(a.y),float(b.y)))
	var stations: PackedFloat64Array=loop.stations_m
	for i in range(n):
		for j in range(i+2,n):
			if i==0 and j==n-1:
				continue
			if hi_x[i]+GUARD<lo_x[j] or hi_x[j]+GUARD<lo_x[i] or hi_y[i]+GUARD<lo_y[j] or hi_y[j]+GUARD<lo_y[i]:
				continue
			var den: float=dx[i]*dy[j]-dy[i]*dx[j]
			var tolerance: float=GUARD*(1.0+absf(dx[i]*dy[j])+absf(dy[i]*dx[j]))
			if absf(den)<=tolerance:
				out.ambiguous.append({"edge_a":i,"edge_b":j,"reason":"near_parallel_boxes"})
				continue
			var qx: float=xs[j]-xs[i]
			var qy: float=ys[j]-ys[i]
			var u: float=(qx*dy[j]-qy*dx[j])/den
			var v: float=(qx*dy[i]-qy*dx[i])/den
			if u < -GUARD or u > 1.0+GUARD or v < -GUARD or v > 1.0+GUARD:
				continue
			if u<=GUARD or u>=1.0-GUARD or v<=GUARD or v>=1.0-GUARD:
				out.ambiguous.append({"edge_a":i,"edge_b":j,"reason":"endpoint_contact"})
				continue
			var end_a: float=stations[i+1] if i+1<n else float(loop.length_m)
			var end_b: float=stations[j+1] if j+1<n else float(loop.length_m)
			out.crossings.append({"edge_a":i,"edge_b":j,"u":u,"v":v,"x_m":xs[i]+u*dx[i],"y_m":ys[i]+u*dy[i],"station_a_m":lerpf(stations[i],end_a,u),"station_b_m":lerpf(stations[j],end_b,v),"height_status":"unknown","grade_separated":false})
	out.edges=n
	out.pairs=n*(n-3)/2
	out.status="inventoried"
	return out

# Inputs are explicit complete vertical occupied intervals in lab metres.
# They must already include body, motion and uncertainty; this function
# does NOT construct them from centre height, infer a bridge, or certify
# a real source. Strict separation including reserve is required.
static func vertical_hypothesis(a: Dictionary,b: Dictionary,reserve: float=0.5) -> Dictionary:
	var out: Dictionary={"status":"unresolved","separated":false,"elevation_verified":false,"sporting_ready":false,"motion_authorized":false}
	if not is_finite(reserve) or reserve<0.0:
		return out
	for body in [a,b]:
		if body.get("unit","")!="laboratory_m" or body.get("kind","")!="synthetic_occupied_height_interval" or not body.get("provenance",null) is String or str(body.provenance).strip_edges().is_empty():
			return out
		if not _num(body.get("low_m",null)) or not _num(body.get("high_m",null)) or float(body.low_m)>=float(body.high_m) or absf(float(body.low_m))>100000.0 or absf(float(body.high_m))>100000.0:
			return out
	var gap: float=maxf(float(a.low_m)-float(b.high_m),float(b.low_m)-float(a.high_m))-reserve
	out["margin_m"]=gap
	out.separated=gap>GUARD
	out.status="synthetic_separated" if out.separated else "vertical_veto"
	return out
