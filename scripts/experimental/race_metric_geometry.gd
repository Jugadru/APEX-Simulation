extends RefCounted
## Research-only geometry; NOT connected to the sporting engine.
## Distances and lateral offsets are SI. Source centreline is schematic
## until replaced by surveyed/georeferenced track coordinates.
const Space = preload("res://scripts/core/race_space_0655.gd")

# A metric centreline does not imply a known road width. Keep the
# width-independent profile usable for every season circuit; do not
# substitute an invented width for missing survey data.
static func build_centerline(track: Dictionary) -> Dictionary:
	var route: Array[Vector2] = Space.route_points(track)
	var lap_m: float = float(track.get("lap_km",0.0))*1000.0
	if route.size()<4 or not is_finite(lap_m) or lap_m<=0.0: return {}
	var raw: float=0.0
	for i in range(route.size()):
		if not route[i].is_finite(): return {}
		var segment: float=route[i].distance_to(route[(i+1)%route.size()])
		if not is_finite(segment) or segment<=0.0: return {}
		raw+=segment
	if not is_finite(raw) or raw<=0.0: return {}
	var scale: float=lap_m/raw
	var points: Array[Vector2]=[]
	var distances: PackedFloat64Array=PackedFloat64Array()
	var total: float=0.0
	for i in range(route.size()):
		distances.append(total)
		points.append(route[i]*scale)
		total+=route[i].distance_to(route[(i+1)%route.size()])*scale
	return {"points_m":points,"distances_m":distances,"length_m":total,"declared_length_m":lap_m,"scale":scale,"geometry_quality":"schematic_scaled_not_surveyed","source_quality":str(track.get("geometry_quality","unknown")),"source":str(track.get("geometry_source","unknown")),"source_id":str(track.get("geometry_source_id","")),"width_status":"unknown","historical_layout_verified":false,"sporting_ready":false}

static func build(track: Dictionary, width_m: float, width_source: String) -> Dictionary:
	if not is_finite(width_m) or width_m<=0.0 or width_source.is_empty(): return {}
	var profile: Dictionary=build_centerline(track)
	if profile.is_empty(): return {}
	profile["width_m"]=width_m
	profile["width_source"]=width_source
	profile["width_status"]="scalar_reference_not_local_survey"
	return profile

# The current data is not a certified 2012 survey. Produce a deterministic
# inventory with missing widths explicit, never activate it in RaceSpace.
static func calendar_profiles(tracks: Array) -> Dictionary:
	var profiles: Dictionary={}
	for track in tracks:
		if not track is Dictionary: return {}
		var code: String=str(track.get("code",""))
		if code.is_empty() or profiles.has(code): return {}
		var profile: Dictionary=build_centerline(track)
		if profile.is_empty(): return {}
		profiles[code]=profile
	return profiles

# Independent edge and inter-vehicle margins; these are test parameters,
# not regulatory limits or a guarantee of safe parallel racing.
static func parallel_capacity(width: float, car_width: float, edge: float, gap: float) -> int:
	if not is_finite(width) or not is_finite(car_width) or not is_finite(edge) or not is_finite(gap) or width<=0.0 or car_width<=0.0 or edge<0.0 or gap<0.0: return 0
	return maxi(0,int(floor((width-2.0*edge+gap)/(car_width+gap))))

static func lane_bounds(left_m: float, right_m: float, car_width: float, edge: float) -> Vector2:
	if not is_finite(left_m) or not is_finite(right_m) or not is_finite(car_width) or not is_finite(edge) or left_m<0.0 or right_m<0.0 or car_width<=0.0 or edge<0.0: return Vector2(INF,-INF)
	return Vector2(-right_m+car_width*0.5+edge,left_m-car_width*0.5-edge)

# Frenet metric ds_path / ds_center. Positive offset is toward the
# positive curvature normal. A singular offset is invalid, never clamped.
static func path_factor(curvature_per_m: float, offset_m: float, offset_slope: float) -> float:
	var longitudinal: float=1.0-curvature_per_m*offset_m
	if not is_finite(longitudinal) or not is_finite(offset_slope) or longitudinal<=0.0: return INF
	return sqrt(longitudinal*longitudinal+offset_slope*offset_slope)

# Constant-offset curvature only. Variable-offset trajectories need
# derivatives and a separate braking/traction envelope.
static func constant_offset_curvature(curvature_per_m: float, offset_m: float) -> float:
	var denominator: float=1.0-curvature_per_m*offset_m
	if not is_finite(denominator) or denominator<=0.0: return INF
	return curvature_per_m/denominator

static func curvature_speed_cap(curvature_per_m: float, lateral_accel: float) -> float:
	if not is_finite(curvature_per_m) or not is_finite(lateral_accel) or lateral_accel<=0.0: return 0.0
	if absf(curvature_per_m)<0.000000001: return INF
	return sqrt(lateral_accel/absf(curvature_per_m))

# Periodic, piecewise-linear left/right road boundaries. Each sample has
# distance along centreline and distances to the two edges, all in metres.
# Source must be explicit; laboratory profiles are not surveyed circuits.
static func width_profile(lap_m: float, samples: Array, source: String) -> Dictionary:
	if not is_finite(lap_m) or lap_m<=0.0 or samples.size()<2 or source.is_empty(): return {}
	var last: float=-1.0
	var knots: Array=[]
	for row in samples:
		if not row is Dictionary or not row.has_all(["s","left","right"]): return {}
		var x: float=float(row.s)
		var left: float=float(row.left)
		var right: float=float(row.right)
		if not is_finite(x) or not is_finite(left) or not is_finite(right) or x<0.0 or x>=lap_m or x<=last or left<=0.0 or right<=0.0: return {}
		if knots.is_empty() and x!=0.0: return {}
		knots.append({"s":x,"left":left,"right":right})
		last=x
	return {"lap_m":lap_m,"knots":knots,"source":source}

# Canonical coordinate for CLOSED spatial lookup only. A negative
# remainder just below zero can round to lap when fposmod adds lap.
# The two endpoints are equivalent on a closed loop, but the lookup
# domain is strictly [0,lap). Do not apply an epsilon or snap interior
# points. Do not use this alone with unwrapped clock cycle counters.
static func periodic_station(s: float,lap: float) -> float:
	if not is_finite(s) or not is_finite(lap) or lap<=0.0: return INF
	var x: float=fposmod(s,lap)
	if x==lap: return 0.0
	return x if is_finite(x) and x>=0.0 and x<lap else INF

# Internal consumers accept only profiles constructed by width_profile().
static func edges_at(profile: Dictionary, s: float) -> Vector2:
	if profile.is_empty() or not is_finite(s): return Vector2(-INF,-INF)
	var lap: float=float(profile.lap_m)
	var x: float=periodic_station(s,lap)
	if not is_finite(x): return Vector2(-INF,-INF)
	var knots: Array=profile.knots
	for i in range(knots.size()):
		var a: Dictionary=knots[i]
		var b: Dictionary=knots[(i+1)%knots.size()]
		var end: float=float(b.s) if i+1<knots.size() else lap
		if x>=float(a.s) and x<end:
			var u: float=(x-float(a.s))/(end-float(a.s))
			return Vector2(lerpf(float(a.left),float(b.left),u),lerpf(float(a.right),float(b.right),u))
	return Vector2(-INF,-INF)

# Conservative edge check: entire longitudinal footprint over the swept
# interval, and full extrema of lateral footprint. Linear interpolation
# reaches its minimum at a knot or interval endpoint, including lap seam.
# May reject a feasible curved/diagonal path; never relax a known edge.
static func swept_edges_clear(profile: Dictionary, s0: float, s1: float, d0: float, d1: float, car_length: float, car_width: float, edge: float) -> bool:
	for v in [s0,s1,d0,d1,car_length,car_width,edge]:
		if not is_finite(float(v)): return false
	if profile.is_empty() or car_length<=0.0 or car_width<=0.0 or edge<0.0 or s1<s0: return false
	var lap: float=float(profile.lap_m)
	var lo: float=s0-car_length*0.5
	var hi: float=s1+car_length*0.5
	if hi-lo>=lap: return false
	var a: Vector2=edges_at(profile,lo)
	var b: Vector2=edges_at(profile,hi)
	var left: float=minf(a.x,b.x)
	var right: float=minf(a.y,b.y)
	var first: int=int(floor(lo/lap))
	for knot in profile.knots:
		for cycle in [first,first+1]:
			var x: float=float(knot.s)+float(cycle)*lap
			if x>=lo and x<=hi:
				left=minf(left,float(knot.left))
				right=minf(right,float(knot.right))
	var bounds: Vector2=lane_bounds(left,right,car_width,edge)
	return minf(d0,d1)>=bounds.x and maxf(d0,d1)<=bounds.y

# Time interval over which the absolute affine relative coordinate is at
# most the inflated half-extent. Contact on the reserved boundary counts
# as conflict. Empty interval represented by (+INF,-INF).
static func _axis_interval(x0: float, x1: float, half_extent: float) -> Vector2:
	var delta: float=x1-x0
	if delta==0.0:
		return Vector2(0.0,1.0) if absf(x0)<=half_extent else Vector2(INF,-INF)
	var t0: float=(-half_extent-x0)/delta
	var t1: float=(half_extent-x0)/delta
	return Vector2(maxf(0.0,minf(t0,t1)),minf(1.0,maxf(t0,t1)))

# Continuous linear swept AABB in unwrapped Frenet coordinates (s,d).
# This is a laboratory primitive, NOT an oriented physical collision test
# on a curved track. Rotated footprints/curvature need their own envelope.
# Distinct longitudinal and lateral margins; no priority or motion edits.
static func swept_conflict(a: Dictionary, b: Dictionary, lap_m: float, longitudinal_gap: float, lateral_gap: float) -> bool:
	if not is_finite(lap_m) or lap_m<=0.0 or not is_finite(longitudinal_gap) or not is_finite(lateral_gap) or longitudinal_gap<0.0 or lateral_gap<0.0: return true
	for car in [a,b]:
		if not car.has_all(["s0","s1","d0","d1","length","width"]): return true
		for key in ["s0","s1","d0","d1","length","width"]:
			if not is_finite(float(car[key])): return true
		if float(car.length)<=0.0 or float(car.width)<=0.0 or float(car.s1)<float(car.s0) or float(car.s1)-float(car.s0)>=lap_m*0.5: return true
	var long_extent: float=(float(a.length)+float(b.length))*0.5+longitudinal_gap
	var lateral_extent: float=(float(a.width)+float(b.width))*0.5+lateral_gap
	if long_extent>=lap_m*0.5: return true
	var lateral: Vector2=_axis_interval(float(a.d0)-float(b.d0),float(a.d1)-float(b.d1),lateral_extent)
	if lateral.x>lateral.y: return false
	var start: float=float(a.s0)-float(b.s0)
	var finish: float=float(a.s1)-float(b.s1)
	var nearest: float=round(start/lap_m)*lap_m
	# Both forward sweeps are < half lap; at most the nearest copy and its
	# two adjacent lap copies can intersect the inflated longitudinal axis.
	for shift in [nearest-lap_m,nearest,nearest+lap_m]:
		var along: Vector2=_axis_interval(start-float(shift),finish-float(shift),long_extent)
		if maxf(along.x,lateral.x)<=minf(along.y,lateral.y): return true
	return false

# Check all pairs in the same frozen frame, including nonadjacent cars.
# No winner, no mutation, no application of an unsafe motion proposal.
static func validate_frame(profile: Dictionary, cars: Array, edge: float, longitudinal_gap: float, lateral_gap: float) -> Dictionary:
	if profile.is_empty(): return {"safe":false,"edges":[],"pairs":[]}
	var edges: Array=[]
	var pairs: Array=[]
	for i in range(cars.size()):
		var a: Dictionary=cars[i]
		if not a.has_all(["s0","s1","d0","d1","length","width"]):
			edges.append(i)
			continue
		if not swept_edges_clear(profile,float(a.s0),float(a.s1),float(a.d0),float(a.d1),float(a.length),float(a.width),edge): edges.append(i)
		for j in range(i+1,cars.size()):
			if swept_conflict(a,cars[j],float(profile.lap_m),longitudinal_gap,lateral_gap): pairs.append([i,j])
	return {"safe":edges.is_empty() and pairs.is_empty(),"edges":edges,"pairs":pairs}

# Signed curvature of a variable-offset path in a differentiable Frenet
# frame. k'=dk/ds, d'=dd/ds, d''=d^2d/ds^2, s in centreline metres.
# Analytic local geometry only; it does not authorize a sporting action.
static func trajectory_curvature(k: float, k_prime: float, d: float, slope: float, second: float) -> float:
	for v in [k,k_prime,d,slope,second]:
		if not is_finite(float(v)): return INF
	var a: float=1.0-k*d
	if a<=0.0: return INF
	var a_prime: float=-k_prime*d-k*slope
	var metric: float=sqrt(a*a+slope*slope)
	return (k*metric*metric+a*second-slope*a_prime)/(metric*metric*metric)

# Quintic blend with zero first and second offset derivatives at both
# endpoints. Consecutive segments may join without a steering discontinuity
# when the underlying centreline curvature is itself continuous.
static func smooth_offset(s: float, span: float, from_d: float, to_d: float) -> Dictionary:
	if not is_finite(s) or not is_finite(span) or not is_finite(from_d) or not is_finite(to_d) or span<=0.0 or s<0.0 or s>span: return {}
	var u: float=s/span
	var delta: float=to_d-from_d
	return {"d":from_d+delta*u*u*u*(10.0+u*(-15.0+6.0*u)), "slope":delta*30.0*u*u*(1.0-u)*(1.0-u)/span,"second":delta*60.0*u*(1.0-u)*(1.0-2.0*u)/(span*span)}

# Laboratory arc with constant centreline curvature, sampled smooth offset.
# Simpson integration uses exact endpoint/midpoint metric. Speed envelopes
# use node and midpoint samples, NOT a continuous proof between samples.
# No surveyed geometry, collision resolution, energy or runtime activation.
static func trajectory_segment(span: float, k: float, from_d: float, to_d: float, steps: int) -> Dictionary:
	if not is_finite(span) or not is_finite(k) or not is_finite(from_d) or not is_finite(to_d) or span<=0.0 or steps<2 or steps>4096: return {}
	var ds: float=span/float(steps)
	var nodes: Array=[]
	var distances: PackedFloat64Array=PackedFloat64Array()
	var interval_curvature: PackedFloat64Array=PackedFloat64Array()
	var length: float=0.0
	for i in range(steps+1):
		var off: Dictionary=smooth_offset(span*float(i)/float(steps),span,from_d,to_d)
		var factor: float=path_factor(k,float(off.d),float(off.slope))
		var curv: float=trajectory_curvature(k,0.0,float(off.d),float(off.slope),float(off.second))
		if not is_finite(factor) or not is_finite(curv): return {}
		nodes.append({"s":span*float(i)/float(steps),"d":off.d,"slope":off.slope,"second":off.second,"curvature":curv,"factor":factor})
		if i==0:
			distances.append(0.0)
			continue
		var mid: Dictionary=smooth_offset(span*(float(i)-0.5)/float(steps),span,from_d,to_d)
		var mid_factor: float=path_factor(k,float(mid.d),float(mid.slope))
		var mid_curv: float=trajectory_curvature(k,0.0,float(mid.d),float(mid.slope),float(mid.second))
		if not is_finite(mid_factor) or not is_finite(mid_curv): return {}
		var prev: Dictionary=nodes[i-1]
		length+=ds*(float(prev.factor)+4.0*mid_factor+factor)/6.0
		distances.append(length)
		interval_curvature.append(maxf(absf(float(prev.curvature)),maxf(absf(mid_curv),absf(curv))))
	return {"nodes":nodes,"distance_m":distances,"interval_curvature":interval_curvature,"length_m":length,"centre_length_m":span}

# Sampled minimum-time envelope with fixed entry and exit speeds.
# Constant independent longitudinal/lateral capacities are illustrative
# test inputs. NOT combined tyre friction or actual powertrain physics.
# Midpoint curvature caps both adjacent nodes conservatively at sample level.
static func traversal(path: Dictionary, entry_mps: float, exit_mps: float, maximum_mps: float, lateral_accel: float, accel: float, brake: float) -> Dictionary:
	for v in [entry_mps,exit_mps,maximum_mps,lateral_accel,accel,brake]:
		if not is_finite(float(v)): return {}
	if path.is_empty() or entry_mps<0.0 or exit_mps<0.0 or maximum_mps<=0.0 or lateral_accel<=0.0 or accel<=0.0 or brake<=0.0: return {}
	var dist: PackedFloat64Array=path.distance_m
	var curves: PackedFloat64Array=path.interval_curvature
	if dist.size()<3 or curves.size()!=dist.size()-1: return {}
	var caps: PackedFloat64Array=PackedFloat64Array()
	caps.resize(dist.size())
	caps.fill(maximum_mps)
	for i in range(curves.size()):
		if not is_finite(curves[i]) or not is_finite(dist[i]) or not is_finite(dist[i+1]) or dist[i+1]<=dist[i]: return {}
		var cap: float=minf(maximum_mps,curvature_speed_cap(curves[i],lateral_accel))
		caps[i]=minf(caps[i],cap)
		caps[i+1]=minf(caps[i+1],cap)
	if entry_mps>caps[0] or exit_mps>caps[-1]: return {}
	var speed: PackedFloat64Array=caps.duplicate()
	speed[0]=entry_mps
	speed[-1]=exit_mps
	for i in range(1,speed.size()):
		var ds: float=dist[i]-dist[i-1]
		speed[i]=minf(speed[i],sqrt(speed[i-1]*speed[i-1]+2.0*accel*ds))
	if speed[-1]<exit_mps-0.000001: return {}
	for i in range(speed.size()-2,-1,-1):
		var ds: float=dist[i+1]-dist[i]
		speed[i]=minf(speed[i],sqrt(speed[i+1]*speed[i+1]+2.0*brake*ds))
	if speed[0]<entry_mps-0.000001: return {}
	var duration: float=0.0
	for i in range(1,speed.size()):
		var sum: float=speed[i]+speed[i-1]
		if sum<=0.0: return {}
		duration+=2.0*(dist[i]-dist[i-1])/sum
	return {"time_s":duration,"speed_mps":speed,"caps_mps":caps,"length_m":path.length_m,"entry_mps":entry_mps,"exit_mps":exit_mps}

# Import a metric centreline and BOTH asymmetric edge offsets without
# stretching coordinates or guessing unknown historical configuration.
# Expected CSV schema is the TUMFTM research source format.
# Source length tolerance is a research diagnostic, not a sport gate.
static func import_metric_csv(csv: String, declared_m: float, provenance: String) -> Dictionary:
	if not is_finite(declared_m) or declared_m<=0.0 or provenance.is_empty(): return {}
	var lines: PackedStringArray=csv.strip_edges().split("\n",false)
	if lines.size()<5 or lines[0].strip_edges()!="# x_m,y_m,w_tr_right_m,w_tr_left_m": return {}
	var rows: Array=[]
	for i in range(1,lines.size()):
		var line: String=lines[i].strip_edges()
		var fields: PackedStringArray=line.split(",",true)
		if fields.size()!=4: return {}
		var values: Array[float]=[]
		for field in fields:
			var token: String=field.strip_edges()
			if not token.is_valid_float(): return {}
			var value: float=token.to_float()
			if not is_finite(value): return {}
			values.append(value)
		if values[2]<=0.0 or values[3]<=0.0: return {}
		rows.append(values)
	# Remove exact repeated closure only if edge metadata agrees.
	if rows[0][0]==rows[-1][0] and rows[0][1]==rows[-1][1]:
		if rows[0][2]!=rows[-1][2] or rows[0][3]!=rows[-1][3]: return {}
		rows.pop_back()
	if rows.size()<4: return {}
	var points: Array[Vector2]=[]
	var samples: Array=[]
	var total: float=0.0
	for i in range(rows.size()):
		var a: Array=rows[i]
		var b: Array=rows[(i+1)%rows.size()]
		var segment: float=sqrt(pow(float(b[0])-float(a[0]),2.0)+pow(float(b[1])-float(a[1]),2.0))
		if not is_finite(segment) or segment<=0.0: return {}
		points.append(Vector2(float(a[0]),float(a[1])))
		samples.append({"s":total,"left":a[3],"right":a[2]})
		total+=segment
	if not is_finite(total) or total<=0.0: return {}
	var edges: Dictionary=width_profile(total,samples,provenance)
	if edges.is_empty(): return {}
	return {"points_m":points,"edges":edges,"length_m":total,"declared_length_m":declared_m,"relative_length_error":absf(total-declared_m)/declared_m,"source":provenance,"width_status":"satellite_estimate_unverified","historical_layout_verified":false,"sporting_ready":false}

# Shape registration for research ONLY. Uniform arc-length sampling, mean
# removal and RMS normalization remove translation and uniform scale.
# No nonuniform warping: local layout disagreements remain in the residual.
static func normalized_loop(points: Array, count: int) -> Array[Vector2]:
	var out: Array[Vector2]=[]
	if points.size()<4 or count<32 or count>512: return out
	var cumulative: PackedFloat64Array=PackedFloat64Array([0.0])
	var length: float=0.0
	for i in range(points.size()):
		var a: Vector2=points[i]
		var b: Vector2=points[(i+1)%points.size()]
		var segment: float=a.distance_to(b)
		if not is_finite(segment) or segment<=0.0: return []
		length+=segment
		cumulative.append(length)
	var mean: Vector2=Vector2.ZERO
	var cursor: int=0
	for i in range(count):
		var x: float=length*float(i)/float(count)
		while cursor+1<points.size() and cumulative[cursor+1]<=x: cursor+=1
		var a: Vector2=points[cursor]
		var b: Vector2=points[(cursor+1)%points.size()]
		var p: Vector2=a.lerp(b,(x-cumulative[cursor])/(cumulative[cursor+1]-cumulative[cursor]))
		out.append(p)
		mean+=p
	mean/=float(count)
	var energy: float=0.0
	for i in range(count):
		out[i]-=mean
		energy+=out[i].length_squared()
	var rms: float=sqrt(energy/float(count))
	if not is_finite(rms) or rms<=0.0: return []
	for i in range(count): out[i]/=rms
	return out

# Test cyclic shifts, both traversal orders and both coordinate handednesses.
# A closed-loop fit cannot certify start timing, race direction or historical
# layout. Explicitly report alternatives instead of silently choosing one.
static func alignment(reference: Array, candidate: Array, count: int=128) -> Dictionary:
	var a: Array[Vector2]=normalized_loop(reference,count)
	var b: Array[Vector2]=normalized_loop(candidate,count)
	if a.size()!=count or b.size()!=count: return {}
	var alternatives: Array=[]
	for reverse in [false,true]:
		for reflect in [false,true]:
			var best: Dictionary={}
			var best_score: float=-INF
			for shift in range(count):
				var dot_sum: float=0.0
				var cross_sum: float=0.0
				for i in range(count):
					var v: Vector2=b[posmod(shift-i if reverse else shift+i,count)]
					if reflect: v.y=-v.y
					dot_sum+=v.dot(a[i])
					cross_sum+=v.cross(a[i])
				var score: float=sqrt(dot_sum*dot_sum+cross_sum*cross_sum)/float(count)
				if score>best_score:
					best_score=score
					best={"reversed":reverse,"reflected":reflect,"source_start_fraction":float(shift)/float(count),"rotation_rad":atan2(cross_sum,dot_sum),"normalized_rms":sqrt(maxf(0.0,2.0-2.0*minf(score,1.0)))}
			alternatives.append(best)
	# Compute explicit point residuals for the best transform in each arm.
	# Direct residuals avoid cancellation in near-perfect synthetic matches.
	for fit in alternatives:
		var squared: float=0.0
		var maximum: float=0.0
		var shift: int=roundi(float(fit.source_start_fraction)*float(count))
		for i in range(count):
			var v: Vector2=b[posmod(shift-i if bool(fit.reversed) else shift+i,count)]
			if bool(fit.reflected): v.y=-v.y
			var error: float=v.rotated(float(fit.rotation_rad)).distance_to(a[i])
			squared+=error*error
			maximum=maxf(maximum,error)
		fit.normalized_rms=sqrt(squared/float(count))
		fit.normalized_max=maximum
	alternatives.sort_custom(func(x,y): return float(x.normalized_rms)<float(y.normalized_rms))
	return {"best":alternatives[0],"alternatives":alternatives,"samples":count,"historical_layout_verified":false,"direction_verified":false,"timing_line_verified":false,"sporting_ready":false}

# Map a reference fraction through a proposed alignment to the ORIGINAL
# source arc length. Reversing traversal swaps left and right. Reflection
# is only a coordinate registration and does not change original widths.
# This is a diagnostic mapping, never a sporting width authorization.
static func aligned_edges(source: Dictionary, fit: Dictionary, reference_fraction: float) -> Vector2:
	if source.is_empty() or not fit.has_all(["source_start_fraction","reversed"]) or not is_finite(reference_fraction) or not is_finite(float(fit.source_start_fraction)): return Vector2(-INF,-INF)
	var u: float=fposmod(float(fit.source_start_fraction)+(-reference_fraction if bool(fit.reversed) else reference_fraction),1.0)
	var edges: Vector2=edges_at(source.edges,u*float(source.length_m))
	return Vector2(edges.y,edges.x) if bool(fit.reversed) else edges

# Import an explicitly identified geographical reference. A local tangent
# equirectangular projection is adequate for this research comparison, not
# survey or altitude data. Do not stretch to the season lap length.
static func import_geojson_reference(raw: String, expected_id: String, expected_location: String, declared_m: float, provenance: String) -> Dictionary:
	if expected_id.is_empty() or expected_location.is_empty() or provenance.is_empty() or not is_finite(declared_m) or declared_m<=0.0: return {}
	var root = JSON.parse_string(raw)
	if not root is Dictionary or str(root.get("type",""))!="FeatureCollection": return {}
	var features = root.get("features",[])
	if not features is Array or features.size()!=1 or not features[0] is Dictionary: return {}
	var feature: Dictionary=features[0]
	var props: Dictionary=feature.get("properties",{})
	if str(props.get("id",""))!=expected_id or str(props.get("Location",""))!=expected_location: return {}
	var geometry: Dictionary=feature.get("geometry",{})
	if str(geometry.get("type",""))!="LineString": return {}
	var coords: Array=geometry.get("coordinates",[])
	if coords.size()<5: return {}
	var origin: Vector2=Vector2.ZERO
	# Store geographic origin as scalar doubles to avoid float32 subtraction.
	var lon0: float=0.0
	var lat0: float=0.0
	var points: Array[Vector2]=[]
	for i in range(coords.size()):
		var c=coords[i]
		if not c is Array or c.size()!=2: return {}
		if not (c[0] is float or c[0] is int) or not (c[1] is float or c[1] is int): return {}
		var lon: float=float(c[0])
		var lat: float=float(c[1])
		if not is_finite(lon) or not is_finite(lat) or absf(lon)>180.0 or absf(lat)>=89.0: return {}
		if i==0:
			lon0=lon
			lat0=lat
		var dx: float=deg_to_rad(lon-lon0)*6371008.8*cos(deg_to_rad(lat0))
		var dy: float=deg_to_rad(lat-lat0)*6371008.8
		if absf(dx)>20000.0 or absf(dy)>20000.0: return {}
		points.append(origin+Vector2(dx,dy))
	if points[0].distance_to(points[-1])>10.0: return {}
	if points[0].distance_to(points[-1])<0.0001: points.pop_back()
	if points.size()<4: return {}
	var total: float=0.0
	for i in range(points.size()):
		var segment: float=points[i].distance_to(points[(i+1)%points.size()])
		if not is_finite(segment) or segment<=0.0: return {}
		total+=segment
	return {"points_m":points,"length_m":total,"declared_length_m":declared_m,"source_id":expected_id,"location":expected_location,"name":str(props.get("Name","")),"source":provenance,"width_status":"unknown","historical_layout_verified":false,"sporting_ready":false}

# Fraction of a source lap with enough STATIC total width for n cars.
# Exact integration of piecewise-linear total width, including the seam.
# Equality is only a packing bound; swept collision rules remain stricter.
# No racing safety, steering, curvature, traffic or historical certification.
static func static_capacity_fraction(profile: Dictionary, n: int, car_width: float, edge: float, gap: float) -> float:
	if profile.is_empty() or n<=0 or not is_finite(car_width) or not is_finite(edge) or not is_finite(gap) or car_width<=0.0 or edge<0.0 or gap<0.0: return -1.0
	var threshold: float=float(n)*car_width+float(n-1)*gap+2.0*edge
	var knots: Array=profile.knots
	var lap: float=float(profile.lap_m)
	var available: float=0.0
	for i in range(knots.size()):
		var a: Dictionary=knots[i]
		var b: Dictionary=knots[(i+1)%knots.size()]
		var end: float=float(b.s) if i+1<knots.size() else lap
		var span: float=end-float(a.s)
		var wa: float=float(a.left)+float(a.right)
		var wb: float=float(b.left)+float(b.right)
		if minf(wa,wb)>=threshold:
			available+=span
		elif maxf(wa,wb)>threshold:
			available+=span*(maxf(wa,wb)-threshold)/absf(wb-wa)
	return available/lap

# Periodic metric station index. For an imported width source, retain its
# original double-precision station knots (not normalized SVG stations).
# The source points are Vector2, so allow a small representation tolerance
# when comparing chord lengths to the original station differences.
static func station_loop(points: Array, edges: Dictionary={}) -> Dictionary:
	if points.size()<4: return {}
	var stations: PackedFloat64Array=PackedFloat64Array()
	var total: float=0.0
	var has_edges: bool=not edges.is_empty()
	if has_edges and (not edges.has_all(["knots","lap_m"]) or edges.knots.size()!=points.size()): return {}
	for i in range(points.size()):
		if not points[i] is Vector2 or not points[(i+1)%points.size()] is Vector2: return {}
		var a: Vector2=points[i]
		var b: Vector2=points[(i+1)%points.size()]
		var chord: float=a.distance_to(b)
		if not a.is_finite() or not is_finite(chord) or chord<=0.0: return {}
		if has_edges:
			var station: float=float(edges.knots[i].s)
			var next: float=float(edges.knots[i+1].s) if i+1<points.size() else float(edges.lap_m)
			if not is_finite(station) or not is_finite(next) or next<=station or absf(next-station-chord)>0.01 or absf(station-total)>0.000001: return {}
			stations.append(station)
			total=next
		else:
			stations.append(total)
			total+=chord
	if not is_finite(total) or total<=0.0: return {}
	return {"points_m":points.duplicate(),"stations_m":stations,"length_m":total,"edges":edges.duplicate(true),"sporting_ready":false}

# Binary search on a validated closed station index; never search by
# nearest spatial point, which would confuse Suzuka's crossing branches.
static func station_point(loop: Dictionary, s: float) -> Vector2:
	if loop.is_empty() or not is_finite(s): return Vector2(INF,INF)
	var lap: float=float(loop.length_m)
	var x: float=periodic_station(s,lap)
	if not is_finite(x): return Vector2(INF,INF)
	var stations: PackedFloat64Array=loop.stations_m
	var points: Array=loop.points_m
	var lo: int=0
	var hi: int=stations.size()
	while hi-lo>1:
		var mid: int=(lo+hi)>>1
		if stations[mid]<=x: lo=mid
		else: hi=mid
	var end: float=stations[lo+1] if lo+1<stations.size() else lap
	var a: Vector2=points[lo]
	var b: Vector2=points[(lo+1)%points.size()]
	return a.lerp(b,(x-stations[lo])/(end-stations[lo]))

# Signed Menger curvature through three points, in source coordinate
# handedness. Zero for collinear nondegenerate points; no radius invented
# for collapsed points. A chord-based estimate, not a smooth survey spline.
static func three_point_curvature(a: Vector2, b: Vector2, c: Vector2) -> float:
	var ab: Vector2=b-a
	var bc: Vector2=c-b
	var ac: Vector2=c-a
	var denominator: float=ab.length()*bc.length()*ac.length()
	if not is_finite(denominator) or denominator<=0.000000001: return INF
	return 2.0*ab.cross(bc)/denominator

static func station_frame(loop: Dictionary, s: float, window_m: float) -> Dictionary:
	if loop.is_empty() or not is_finite(s) or not is_finite(window_m) or window_m<=0.0 or window_m>=float(loop.length_m)*0.25: return {}
	var a: Vector2=station_point(loop,s-window_m)
	var b: Vector2=station_point(loop,s)
	var c: Vector2=station_point(loop,s+window_m)
	var tangent: Vector2=(c-a).normalized()
	var curvature: float=three_point_curvature(a,b,c)
	if not tangent.is_finite() or tangent.length_squared()<0.5 or not is_finite(curvature): return {}
	return {"point":b,"tangent":tangent,"normal":Vector2(-tangent.y,tangent.x),"curvature":curvature}

# Fixed-offset full-lap laboratory candidates. Width checks are exact only
# for the static Frenet lateral interval, not an oriented swept footprint.
# No permission to drive a trajectory: all outputs remain non-sporting.
static func constant_offset_lap(loop: Dictionary, offset: float, window_m: float, sample_m: float, car_width: float, edge: float, include_samples: bool=false) -> Dictionary:
	if loop.is_empty(): return {}
	for value in [offset,window_m,sample_m,car_width,edge]:
		if not is_finite(float(value)): return {}
	if window_m<=0.0 or sample_m<=0.0 or car_width<=0.0 or edge<0.0: return {}
	var lap: float=float(loop.length_m)
	var n: int=ceili(lap/sample_m)
	if n<8 or n>8192: return {}
	var edges: Dictionary=loop.edges
	var width_status: String="unknown"
	if not edges.is_empty():
		width_status="static_lateral_interval_clear"
		for knot in edges.knots:
			var bounds: Vector2=lane_bounds(float(knot.left),float(knot.right),car_width,edge)
			if offset<bounds.x or offset>bounds.y:
				return {"accepted":false,"reason":"static_width","sporting_ready":false}
	var points: Array[Vector2]=[]
	var peak_center: float=0.0
	for i in range(n):
		var frame: Dictionary=station_frame(loop,lap*float(i)/float(n),window_m)
		if frame.is_empty(): return {"accepted":false,"reason":"invalid_frame","sporting_ready":false}
		var k: float=float(frame.curvature)
		if 1.0-k*offset<=0.0: return {"accepted":false,"reason":"sampled_singular_offset","sporting_ready":false}
		var p: Vector2=frame.point
		var normal: Vector2=frame.normal
		points.append(p+normal*offset)
		peak_center=maxf(peak_center,absf(k))
	var total: float=0.0
	var peak_path: float=0.0
	var segments: PackedFloat64Array=PackedFloat64Array()
	var curvature: PackedFloat64Array=PackedFloat64Array()
	for i in range(n):
		var chord: float=points[i].distance_to(points[(i+1)%n])
		var k: float=three_point_curvature(points[posmod(i-1,n)],points[i],points[(i+1)%n])
		if not is_finite(chord) or chord<=0.0 or not is_finite(k): return {"accepted":false,"reason":"invalid_path","sporting_ready":false}
		total+=chord
		peak_path=maxf(peak_path,absf(k))
		if include_samples:
			segments.append(chord)
			curvature.append(k)
	var result: Dictionary={"accepted":true,"length_m":total,"samples":n,"offset_m":offset,"window_m":window_m,"peak_center_curvature":peak_center,"peak_path_curvature":peak_path,"width_status":width_status,"sporting_ready":false}
	if include_samples:
		result["segments_m"]=segments
		result["node_curvature"]=curvature
	return result

# Research-only conservative sampled friction ellipse. For one segment,
# use the larger endpoint squared speed and absolute curvature. The
# longitudinal budget is the appropriate acceleration OR braking limit.
# This is not a continuous tyre model, aero map or real 2012 car calibration.
static func ellipse_utilization(q0: float, q1: float, ds: float, k: float, lateral: float, accel: float, brake: float) -> float:
	if not is_finite(q0) or not is_finite(q1) or not is_finite(ds) or not is_finite(k) or not is_finite(lateral) or not is_finite(accel) or not is_finite(brake) or q0<0.0 or q1<0.0 or ds<=0.0 or lateral<=0.0 or accel<=0.0 or brake<=0.0: return INF
	var limit: float=accel if q1>=q0 else brake
	var longitudinal: float=(q1-q0)/(2.0*ds*limit)
	var sideways: float=absf(k)*maxf(q0,q1)/lateral
	return longitudinal*longitudinal+sideways*sideways

# Monotone bound on the higher endpoint given the lower endpoint.
# Bisection only decreases speed; never creates extra grip or acceleration.
static func _ellipse_upper(low_q: float, high_q: float, ds: float, k: float, lateral: float, longitudinal: float) -> float:
	if high_q<=low_q: return high_q
	if ellipse_utilization(low_q,high_q,ds,k,lateral,longitudinal,longitudinal)<=1.0: return high_q
	var lo: float=low_q
	var hi: float=high_q
	for iteration in range(48):
		var mid: float=(lo+hi)*0.5
		if ellipse_utilization(low_q,mid,ds,k,lateral,longitudinal,longitudinal)<=1.0: lo=mid
		else: hi=mid
	return lo

# Closed lap speed envelope, including braking across the timing seam.
# Node caps use both adjacent sampled edges. Forward/backward relaxation
# has a bounded convergence budget and an independent final edge audit.
# All lengths and speeds are SI; no artificial lap-time target.
static func periodic_speed_profile(segments: PackedFloat64Array, curvature: PackedFloat64Array, maximum_mps: float, lateral: float, accel: float, brake: float, fixed_edge_bounds: PackedFloat64Array=PackedFloat64Array()) -> Dictionary:
	var n: int=segments.size()
	if n<3 or n>8192 or curvature.size()!=n or (not fixed_edge_bounds.is_empty() and fixed_edge_bounds.size()!=n): return {}
	for v in [maximum_mps,lateral,accel,brake]:
		if not is_finite(float(v)) or float(v)<=0.0: return {}
	var edges: PackedFloat64Array=PackedFloat64Array()
	var q: PackedFloat64Array=PackedFloat64Array()
	edges.resize(n)
	q.resize(n)
	q.fill(maximum_mps*maximum_mps)
	for i in range(n):
		if not is_finite(segments[i]) or segments[i]<=0.0 or not is_finite(curvature[i]): return {}
		var j: int=(i+1)%n
		var k: float=maxf(absf(curvature[i]),absf(curvature[j]))
		if not is_finite(k): return {}
		if not fixed_edge_bounds.is_empty():
			var bound: float=fixed_edge_bounds[i]
			if not is_finite(bound) or bound<k: return {}
			k=bound
		edges[i]=k
		if k>0.0:
			var cap: float=lateral/k
			q[i]=minf(q[i],cap)
			q[j]=minf(q[j],cap)
	var converged: bool=false
	var iterations: int=0
	for sweep in range(64):
		var change: float=0.0
		for i in range(n):
			var j: int=(i+1)%n
			var upper: float=_ellipse_upper(q[i],q[j],segments[i],edges[i],lateral,accel)
			change=maxf(change,q[j]-upper)
			q[j]=upper
		for i in range(n-1,-1,-1):
			var j: int=(i+1)%n
			var upper: float=_ellipse_upper(q[j],q[i],segments[i],edges[i],lateral,brake)
			change=maxf(change,q[i]-upper)
			q[i]=upper
		iterations=sweep+1
		if change<=0.00000001:
			converged=true
			break
	if not converged: return {"accepted":false,"reason":"nonconvergent","sporting_ready":false}
	var speed: PackedFloat64Array=PackedFloat64Array()
	var elapsed: float=0.0
	var length: float=0.0
	var max_usage: float=0.0
	var braking_edges: int=0
	for i in range(n):
		var j: int=(i+1)%n
		var usage: float=ellipse_utilization(q[i],q[j],segments[i],edges[i],lateral,accel,brake)
		var v: float=sqrt(q[i])
		var next: float=sqrt(q[j])
		if not is_finite(usage) or usage>1.0000001 or not is_finite(v) or not is_finite(next) or v+next<=0.0: return {"accepted":false,"reason":"ellipse_audit","sporting_ready":false}
		speed.append(v)
		elapsed+=2.0*segments[i]/(v+next)
		length+=segments[i]
		max_usage=maxf(max_usage,usage)
		if next<v-0.000001: braking_edges+=1
	return {"accepted":true,"time_s":elapsed,"length_m":length,"speed_mps":speed,"edge_curvature":edges,"max_ellipse_squared":max_usage,"braking_edges":braking_edges,"iterations":iterations,"sporting_ready":false}

# Build a single immutable diagnostic path at the ORIGINAL source knots.
# Fixed physical support for normal/curvature, independent of solver grid.
# This does not smooth or certify the true road surface; polyline vertices
# still represent corners and the support-based curvature is an estimate.
static func fixed_support_path(loop: Dictionary, offset: float, support_m: float, car_width: float, edge: float) -> Dictionary:
	if loop.is_empty() or not is_finite(offset) or not is_finite(support_m) or not is_finite(car_width) or not is_finite(edge) or support_m<=0.0 or car_width<=0.0 or edge<0.0: return {}
	var width_status: String="unknown"
	if not loop.edges.is_empty():
		width_status="static_lateral_interval_clear"
		for knot in loop.edges.knots:
			var bounds: Vector2=lane_bounds(float(knot.left),float(knot.right),car_width,edge)
			if offset<bounds.x or offset>bounds.y: return {"accepted":false,"reason":"static_width","sporting_ready":false}
	var pts: Array[Vector2]=[]
	for station in loop.stations_m:
		var frame: Dictionary=station_frame(loop,float(station),support_m)
		if frame.is_empty(): return {"accepted":false,"reason":"invalid_frame","sporting_ready":false}
		if 1.0-float(frame.curvature)*offset<=0.0: return {"accepted":false,"reason":"sampled_singular_offset","sporting_ready":false}
		var p: Vector2=frame.point
		var normal: Vector2=frame.normal
		pts.append(p+normal*offset)
	var path: Dictionary=station_loop(pts)
	if path.is_empty(): return {"accepted":false,"reason":"invalid_path","sporting_ready":false}
	var k: PackedFloat64Array=PackedFloat64Array()
	var segments: PackedFloat64Array=PackedFloat64Array()
	for i in range(pts.size()):
		var frame: Dictionary=station_frame(path,path.stations_m[i],support_m)
		if frame.is_empty(): return {"accepted":false,"reason":"invalid_support","sporting_ready":false}
		k.append(float(frame.curvature))
		var next: float=path.stations_m[i+1] if i+1<pts.size() else float(path.length_m)
		segments.append(next-path.stations_m[i])
	var bounds: PackedFloat64Array=PackedFloat64Array()
	for i in range(k.size()):
		bounds.append(maxf(absf(k[i]),absf(k[(i+1)%k.size()])))
	return {"accepted":true,"segments_m":segments,"node_curvature":k,"edge_bounds":bounds,"length_m":path.length_m,"support_m":support_m,"width_status":width_status,"sporting_ready":false}

# Subdivide source edges without recomputing geometry or curvature bounds.
# Nested integer refinement makes the underlying model identical between
# arms. A bound is only on the support-based approximation, not the road.
static func refine_fixed_support(path: Dictionary, subdivisions: int) -> Dictionary:
	if not bool(path.get("accepted",false)) or subdivisions<1 or subdivisions>8: return {}
	var ds: PackedFloat64Array=path.segments_m
	var k: PackedFloat64Array=path.node_curvature
	var bound: PackedFloat64Array=path.edge_bounds
	if ds.size()<3 or ds.size()*subdivisions>8192 or k.size()!=ds.size() or bound.size()!=ds.size(): return {}
	var out_ds: PackedFloat64Array=PackedFloat64Array()
	var out_k: PackedFloat64Array=PackedFloat64Array()
	var out_bound: PackedFloat64Array=PackedFloat64Array()
	for i in range(ds.size()):
		var j: int=(i+1)%ds.size()
		if not is_finite(ds[i]) or ds[i]<=0.0 or not is_finite(k[i]) or not is_finite(k[j]) or not is_finite(bound[i]) or bound[i]<maxf(absf(k[i]),absf(k[j])): return {}
		for u in range(subdivisions):
			out_ds.append(ds[i]/float(subdivisions))
			out_k.append(lerpf(k[i],k[j],float(u)/float(subdivisions)))
			out_bound.append(bound[i])
	return {"segments_m":out_ds,"node_curvature":out_k,"edge_bounds":out_bound,"sporting_ready":false}

# C1 Hermite laboratory centreline. Each knot shares a unit tangent
# (bisector of neighbouring source chord directions). Control coordinates
# are local to the original edge to reduce float32 cancellation.
# The interpolation follows source knots, not a certified road surface.
static func cubic_centerline(loop: Dictionary) -> Dictionary:
	if loop.is_empty(): return {}
	var pts: Array=loop.points_m
	var stations: PackedFloat64Array=loop.stations_m
	var n: int=pts.size()
	if n<4 or stations.size()!=n: return {}
	var tangents: Array[Vector2]=[]
	for i in range(n):
		var p: Vector2=pts[i]
		var prev: Vector2=pts[posmod(i-1,n)]
		var next: Vector2=pts[(i+1)%n]
		var tangent: Vector2=(p-prev).normalized()+(next-p).normalized()
		if not tangent.is_finite() or tangent.length_squared()<0.000001: return {}
		tangents.append(tangent.normalized())
	var curves: Array=[]
	for i in range(n):
		var j: int=(i+1)%n
		var p: Vector2=pts[i]
		var end: Vector2=pts[j]
		var h: float=(stations[j] if j!=0 else float(loop.length_m))-stations[i]
		if not is_finite(h) or h<=0.0: return {}
		var chord: Vector2=end-p
		curves.append({"origin":p,"station_span_m":h,"control":[Vector2.ZERO,tangents[i]*(h/3.0),chord-tangents[j]*(h/3.0),chord]})
	return {"curves":curves,"source_length_m":loop.length_m,"sporting_ready":false}

static func cubic_derivatives(control: Array, u: float) -> Dictionary:
	if control.size()!=4 or not is_finite(u) or u<0.0 or u>1.0: return {}
	for p in control:
		if not p is Vector2 or not p.is_finite(): return {}
	var a: Vector2=control[0]
	var b: Vector2=control[1]
	var c: Vector2=control[2]
	var d: Vector2=control[3]
	var v0: Vector2=3.0*(b-a)
	var v1: Vector2=3.0*(c-b)
	var v2: Vector2=3.0*(d-c)
	var v: Vector2=v0.lerp(v1,u).lerp(v1.lerp(v2,u),u)
	var acc: Vector2=(2.0*(v1-v0)).lerp(2.0*(v2-v1),u)
	var speed: float=v.length()
	if not is_finite(speed) or speed<=0.0000001: return {}
	var k: float=v.cross(acc)/(speed*speed*speed)
	if not is_finite(k): return {}
	return {"derivative":v,"second_derivative":acc,"curvature":k}

# In exact arithmetic: derivative lies in the quadratic Bezier hull,
# second derivative in its linear hull. A positive projection lower bound
# guarantees nonzero derivative; max pairwise cross products bound the
# numerator of curvature. Numerical padding is not formal interval arithmetic.
static func cubic_leaf_bounds(control: Array) -> Dictionary:
	if control.size()!=4: return {}
	for p in control:
		if not p is Vector2 or not p.is_finite(): return {}
	var a: Vector2=control[0]
	var b: Vector2=control[1]
	var c: Vector2=control[2]
	var d: Vector2=control[3]
	var chord: Vector2=d-a
	var length_lower: float=chord.length()
	if not is_finite(length_lower) or length_lower<=0.0000001: return {}
	var axis: Vector2=chord/length_lower
	var v0: Vector2=3.0*(b-a)
	var v1: Vector2=3.0*(c-b)
	var v2: Vector2=3.0*(d-c)
	var acc0: Vector2=2.0*(v1-v0)
	var acc1: Vector2=2.0*(v2-v1)
	var projection: float=minf(v0.dot(axis),minf(v1.dot(axis),v2.dot(axis)))
	if not is_finite(projection) or projection<=0.0000001: return {}
	var numerator: float=0.0
	for v in [v0,v1,v2]:
		numerator=maxf(numerator,absf(v.cross(acc0)))
		numerator=maxf(numerator,absf(v.cross(acc1)))
	var k_bound: float=numerator/(projection*projection*projection)
	var length_upper: float=a.distance_to(b)+b.distance_to(c)+c.distance_to(d)
	if not is_finite(k_bound) or not is_finite(length_upper): return {}
	return {"curvature_upper":k_bound*(1.0+0.00002)+0.00000001,"length_lower":length_lower,"length_upper":maxf(length_lower,length_upper),"projection_lower":projection}

static func cubic_split(control: Array) -> Array:
	var a: Vector2=control[0]
	var b: Vector2=control[1]
	var c: Vector2=control[2]
	var d: Vector2=control[3]
	var ab: Vector2=a.lerp(b,0.5)
	var bc: Vector2=b.lerp(c,0.5)
	var cd: Vector2=c.lerp(d,0.5)
	var abc: Vector2=ab.lerp(bc,0.5)
	var bcd: Vector2=bc.lerp(cd,0.5)
	var mid: Vector2=abc.lerp(bcd,0.5)
	return [[a,ab,abc,mid],[mid,bcd,cd,d]]

# Nested subdivision computes bounds on the SAME continuous cubic.
# A degenerate or unresolved leaf is never assigned a fabricated radius.
static func cubic_bounds(control: Array, depth: int) -> Dictionary:
	if control.size()!=4 or depth<0 or depth>6: return {}
	for p in control:
		if not p is Vector2 or not p.is_finite(): return {}
	if depth==0:
		var bound: Dictionary=cubic_leaf_bounds(control)
		if bound.is_empty(): return {}
		var sampled: float=0.0
		for u in [0.0,0.5,1.0]:
			var frame: Dictionary=cubic_derivatives(control,u)
			if frame.is_empty(): return {}
			sampled=maxf(sampled,absf(float(frame.curvature)))
		bound["sampled_peak"]=sampled
		bound["leaves"]=1
		return bound
	var children: Array=cubic_split(control)
	var a: Dictionary=cubic_bounds(children[0],depth-1)
	var b: Dictionary=cubic_bounds(children[1],depth-1)
	if a.is_empty() or b.is_empty(): return {}
	return {"curvature_upper":maxf(float(a.curvature_upper),float(b.curvature_upper)),"sampled_peak":maxf(float(a.sampled_peak),float(b.sampled_peak)),"length_lower":float(a.length_lower)+float(b.length_lower),"length_upper":float(a.length_upper)+float(b.length_upper),"leaves":int(a.leaves)+int(b.leaves)}

# Bound deviation from the original finite source chord using its convex
# control hull. This is not a width transfer or a vehicle footprint check.
static func cubic_chord_deviation(control: Array) -> float:
	if control.size()!=4: return INF
	var a: Vector2=control[0]
	var b: Vector2=control[3]
	var chord: Vector2=b-a
	var q: float=chord.length_squared()
	if q<=0.0 or not is_finite(q): return INF
	var deviation: float=0.0
	for p in control:
		var v: Vector2=p
		var u: float=clampf((v-a).dot(chord)/q,0.0,1.0)
		deviation=maxf(deviation,v.distance_to(a+chord*u))
	return deviation

# Periodic interpolating cubic spline with C2 joins in source-station
# parameter. Solve for second derivatives in scalar float64 arrays.
# Jacobi iteration is contractive (off-diagonal sum / diagonal = 1/2).
# Local Bezier controls are float32 Vector2, so the exported curve's
# continuity must be audited independently rather than assumed.
static func periodic_c2_centerline(loop: Dictionary) -> Dictionary:
	if loop.is_empty(): return {}
	var pts: Array=loop.points_m
	var stations: PackedFloat64Array=loop.stations_m
	var n: int=pts.size()
	if n<4 or n>8192 or stations.size()!=n: return {}
	var h: PackedFloat64Array=PackedFloat64Array()
	var sx: PackedFloat64Array=PackedFloat64Array()
	var sy: PackedFloat64Array=PackedFloat64Array()
	for i in range(n):
		var j: int=(i+1)%n
		var span: float=(stations[j] if j!=0 else float(loop.length_m))-stations[i]
		var a: Vector2=pts[i]
		var b: Vector2=pts[j]
		if not a.is_finite() or not b.is_finite() or not is_finite(span) or span<=0.0: return {}
		h.append(span)
		sx.append((float(b.x)-float(a.x))/span)
		sy.append((float(b.y)-float(a.y))/span)
	var mx: PackedFloat64Array=PackedFloat64Array()
	var my: PackedFloat64Array=PackedFloat64Array()
	mx.resize(n)
	my.resize(n)
	mx.fill(0.0)
	my.fill(0.0)
	var iterations: int=0
	var converged: bool=false
	for sweep in range(64):
		var nx: PackedFloat64Array=PackedFloat64Array()
		var ny: PackedFloat64Array=PackedFloat64Array()
		nx.resize(n)
		ny.resize(n)
		var change: float=0.0
		for i in range(n):
			var p: int=posmod(i-1,n)
			var j: int=(i+1)%n
			var diagonal: float=2.0*(h[p]+h[i])
			nx[i]=(6.0*(sx[i]-sx[p])-h[p]*mx[p]-h[i]*mx[j])/diagonal
			ny[i]=(6.0*(sy[i]-sy[p])-h[p]*my[p]-h[i]*my[j])/diagonal
			if not is_finite(nx[i]) or not is_finite(ny[i]): return {}
			change=maxf(change,maxf(absf(nx[i]-mx[i]),absf(ny[i]-my[i])))
		mx=nx
		my=ny
		iterations=sweep+1
		if change<=0.000000000001:
			converged=true
			break
	if not converged: return {}
	var residual: float=0.0
	var curves: Array=[]
	for i in range(n):
		var p: int=posmod(i-1,n)
		var j: int=(i+1)%n
		var diagonal: float=2.0*(h[p]+h[i])
		var rx: float=(h[p]*mx[p]+diagonal*mx[i]+h[i]*mx[j]-6.0*(sx[i]-sx[p]))/diagonal
		var ry: float=(h[p]*my[p]+diagonal*my[i]+h[i]*my[j]-6.0*(sy[i]-sy[p]))/diagonal
		residual=maxf(residual,maxf(absf(rx),absf(ry)))
		var start: Vector2=pts[i]
		var finish: Vector2=pts[j]
		var chord: Vector2=finish-start
		var v0x: float=sx[i]-h[i]*(2.0*mx[i]+mx[j])/6.0
		var v0y: float=sy[i]-h[i]*(2.0*my[i]+my[j])/6.0
		var v1x: float=sx[i]+h[i]*(mx[i]+2.0*mx[j])/6.0
		var v1y: float=sy[i]+h[i]*(my[i]+2.0*my[j])/6.0
		var c1: Vector2=Vector2(v0x*h[i]/3.0,v0y*h[i]/3.0)
		var c2: Vector2=Vector2(float(chord.x)-v1x*h[i]/3.0,float(chord.y)-v1y*h[i]/3.0)
		if not c1.is_finite() or not c2.is_finite(): return {}
		curves.append({"origin":start,"station_span_m":h[i],"control":[Vector2.ZERO,c1,c2,chord]})
	if not is_finite(residual) or residual>0.000000000002: return {}
	return {"curves":curves,"source_length_m":loop.length_m,"iterations":iterations,"normalized_residual":residual,"model":"periodic_c2_interpolating_cubic","sporting_ready":false}

# Compare actual local control derivatives across every knot and seam.
# No assumption that a mathematical spline survives storage rounding.
static func cubic_join_audit(path: Dictionary) -> Dictionary:
	if path.is_empty(): return {}
	var curves: Array=path.curves
	if curves.size()<4: return {}
	var position_error: float=0.0
	var first_error: float=0.0
	var second_error: float=0.0
	var curvature_jump: float=0.0
	var max_deviation: float=0.0
	for i in range(curves.size()):
		var a: Dictionary=curves[i]
		var b: Dictionary=curves[(i+1)%curves.size()]
		var end: Dictionary=cubic_derivatives(a.control,1.0)
		var start: Dictionary=cubic_derivatives(b.control,0.0)
		var ha: float=float(a.station_span_m)
		var hb: float=float(b.station_span_m)
		if end.is_empty() or start.is_empty() or ha<=0.0 or hb<=0.0: return {}
		var endpoint: Vector2=a.origin+a.control[3]
		var nextpoint: Vector2=b.origin+b.control[0]
		position_error=maxf(position_error,endpoint.distance_to(nextpoint))
		var v0: Vector2=end.derivative/ha
		var v1: Vector2=start.derivative/hb
		var m0: Vector2=end.second_derivative/(ha*ha)
		var m1: Vector2=start.second_derivative/(hb*hb)
		first_error=maxf(first_error,v0.distance_to(v1))
		second_error=maxf(second_error,m0.distance_to(m1))
		curvature_jump=maxf(curvature_jump,absf(float(end.curvature)-float(start.curvature)))
		max_deviation=maxf(max_deviation,cubic_chord_deviation(a.control))
	return {"position_error_m":position_error,"first_derivative_jump":first_error,"second_derivative_jump_per_m":second_error,"curvature_jump_per_m":curvature_jump,"control_hull_deviation_m":max_deviation,"sporting_ready":false}

# Bridge continuous cubic geometry to the existing periodic speed solver.
# Keep each original cubic edge fixed, with a depth-3 geometric bracket
# (or explicitly requested depth). Use its lower arc-length estimate as
# the solver distance, rather than crediting unverified extra acceleration
# distance. Report the upper estimate separately: time is a diagnostic
# based on the lower distances, NOT an upper bound on actual lap time.
# C1 has one-sided curvature jumps: at shared nodes use the larger absolute
# endpoint demand and expand both adjacent edge bounds if necessary.
static func cubic_speed_path(path: Dictionary, depth: int=3) -> Dictionary:
	if path.is_empty() or depth<0 or depth>6 or not path.has("curves"): return {}
	var curves: Array=path.curves
	var n: int=curves.size()
	if n<4 or n>8192: return {}
	var ds: PackedFloat64Array=PackedFloat64Array()
	var bound: PackedFloat64Array=PackedFloat64Array()
	var nodes: PackedFloat64Array=PackedFloat64Array()
	var lower: float=0.0
	var upper: float=0.0
	var max_bracket: float=0.0
	var peak: float=0.0
	nodes.resize(n)
	nodes.fill(0.0)
	for i in range(n):
		var curve: Dictionary=curves[i]
		var b: Dictionary=cubic_bounds_float64(curve.control,depth)
		var a0: Dictionary=cubic_derivatives(curve.control,0.0)
		var a1: Dictionary=cubic_derivatives(curve.control,1.0)
		if b.is_empty() or a0.is_empty() or a1.is_empty():
			return {"accepted":false,"reason":"unresolved_cubic_edge","edge":i,"sporting_ready":false}
		var lo: float=float(b.length_lower)
		var hi: float=float(b.length_upper)
		var k: float=float(b.curvature_upper)
		if not is_finite(lo) or not is_finite(hi) or not is_finite(k) or lo<=0.0 or hi<lo or k<0.0:
			return {"accepted":false,"reason":"invalid_cubic_bound","edge":i,"sporting_ready":false}
		# Independent original-parameter samples check that splitting and
		# numerical storage did not understate the computed curvature.
		for sample in range(17):
			var u: float=float(sample)/16.0
			var probe: Dictionary=cubic_derivatives(curve.control,u)
			var scalar_probe: float=cubic_curvature_float64(curve.control,u)
			if probe.is_empty() or not is_finite(scalar_probe) or absf(float(probe.curvature))>k+0.000001 or absf(scalar_probe)>k+0.000001:
				return {"accepted":false,"reason":"curvature_probe_exceeds_bound","edge":i,"sample":sample,"bound":k,"probe_float32":probe.get("curvature",null),"probe_float64":scalar_probe if is_finite(scalar_probe) else null,"sporting_ready":false}
		ds.append(lo)
		bound.append(k)
		nodes[i]=maxf(nodes[i],absf(float(a0.curvature)))
		var j: int=(i+1)%n
		nodes[j]=maxf(nodes[j],absf(float(a1.curvature)))
		lower+=lo
		upper+=hi
		max_bracket=maxf(max_bracket,hi-lo)
	for i in range(n):
		bound[i]=maxf(bound[i],maxf(nodes[i],nodes[(i+1)%n]))
		peak=maxf(peak,bound[i])
	return {"accepted":true,"segments_m":ds,"node_curvature":nodes,"edge_bounds":bound,"length_m":lower,"length_upper_m":upper,"max_edge_length_bracket_m":max_bracket,"peak_edge_curvature":peak,"depth":depth,"width_status":"unverified_continuous_geometry","sporting_ready":false}

# Float64 scalar subdivision: Vector2 controls are read ONCE; never
# round intermediate de Casteljau points back to float32. In particular,
# nearly straight curves suffer cancellation in second derivatives after
# repeated float32 splits. These are numerical hull bounds, not formal
# interval arithmetic. Keep the earlier independent float32 audit intact.
static func _split_scalar_cubic(a: PackedFloat64Array) -> Array:
	var ab: float=(a[0]+a[1])*0.5
	var bc: float=(a[1]+a[2])*0.5
	var cd: float=(a[2]+a[3])*0.5
	var abc: float=(ab+bc)*0.5
	var bcd: float=(bc+cd)*0.5
	var mid: float=(abc+bcd)*0.5
	return [PackedFloat64Array([a[0],ab,abc,mid]),PackedFloat64Array([mid,bcd,cd,a[3]])]

static func _scalar_cubic_bounds(x: PackedFloat64Array, y: PackedFloat64Array, depth: int) -> Dictionary:
	if depth>0:
		var xs: Array=_split_scalar_cubic(x)
		var ys: Array=_split_scalar_cubic(y)
		var a: Dictionary=_scalar_cubic_bounds(xs[0],ys[0],depth-1)
		var b: Dictionary=_scalar_cubic_bounds(xs[1],ys[1],depth-1)
		if a.is_empty() or b.is_empty(): return {}
		return {"curvature_upper":maxf(float(a.curvature_upper),float(b.curvature_upper)),"length_lower":float(a.length_lower)+float(b.length_lower),"length_upper":float(a.length_upper)+float(b.length_upper)}
	var dx: float=x[3]-x[0]
	var dy: float=y[3]-y[0]
	var chord: float=sqrt(dx*dx+dy*dy)
	if not is_finite(chord) or chord<=0.0000001: return {}
	var vx: PackedFloat64Array=PackedFloat64Array()
	var vy: PackedFloat64Array=PackedFloat64Array()
	var projection: float=INF
	var polygon: float=0.0
	for i in range(3):
		var px: float=x[i+1]-x[i]
		var py: float=y[i+1]-y[i]
		vx.append(3.0*px)
		vy.append(3.0*py)
		projection=minf(projection,(vx[i]*dx+vy[i]*dy)/chord)
		polygon+=sqrt(px*px+py*py)
	if not is_finite(projection) or projection<=0.0000001: return {}
	var numerator: float=0.0
	for i in range(3):
		for j in range(2):
			var ax: float=2.0*(vx[j+1]-vx[j])
			var ay: float=2.0*(vy[j+1]-vy[j])
			numerator=maxf(numerator,absf(vx[i]*ay-vy[i]*ax))
	var curvature: float=numerator/(projection*projection*projection)
	if not is_finite(curvature) or not is_finite(polygon): return {}
	return {"curvature_upper":curvature*(1.0+0.00002)+0.00000001,"length_lower":chord*(1.0-0.000000000001),"length_upper":maxf(chord,polygon)*(1.0+0.000000000001)}

static func cubic_bounds_float64(control: Array, depth: int) -> Dictionary:
	if control.size()!=4 or depth<0 or depth>6: return {}
	var x: PackedFloat64Array=PackedFloat64Array()
	var y: PackedFloat64Array=PackedFloat64Array()
	for p in control:
		if not p is Vector2 or not p.is_finite(): return {}
		x.append(float(p.x))
		y.append(float(p.y))
	return _scalar_cubic_bounds(x,y,depth)

# Independent original-parameter polynomial evaluation (no subdivision).
static func cubic_curvature_float64(control: Array, u: float) -> float:
	if control.size()!=4 or not is_finite(u) or u<0.0 or u>1.0: return INF
	for p in control:
		if not p is Vector2 or not p.is_finite(): return INF
	var vx: PackedFloat64Array=PackedFloat64Array()
	var vy: PackedFloat64Array=PackedFloat64Array()
	for i in range(3):
		vx.append(3.0*(float(control[i+1].x)-float(control[i].x)))
		vy.append(3.0*(float(control[i+1].y)-float(control[i].y)))
	var v: float=1.0-u
	var dx: float=v*v*vx[0]+2.0*v*u*vx[1]+u*u*vx[2]
	var dy: float=v*v*vy[0]+2.0*v*u*vy[1]+u*u*vy[2]
	var ax: float=2.0*(v*(vx[1]-vx[0])+u*(vx[2]-vx[1]))
	var ay: float=2.0*(v*(vy[1]-vy[0])+u*(vy[2]-vy[1]))
	var speed: float=sqrt(dx*dx+dy*dy)
	if not is_finite(speed) or speed<=0.0000001: return INF
	return (dx*ay-dy*ax)/(speed*speed*speed)

# Stage 17: finite, deterministic candidate family. Offsets are measured
# against the original source knots, with fixed physical look-around.
# Reconstruct in the ORIGINAL station parameter to preserve correspondence.
# This is not a global minimum-time optimizer or a real road survey.
static func lateral_candidate(loop: Dictionary, mode: String, amplitude: float, support_m: float=30.0, phase_m: float=0.0, exit_bias: float=0.0) -> Dictionary:
	if loop.is_empty() or not mode in ["center","constant","curvature"] or not is_finite(amplitude) or not is_finite(support_m) or support_m<=0.0 or not is_finite(phase_m): return {}
	if (mode!="curvature" and phase_m!=0.0) or absf(phase_m)>=float(loop.length_m)*0.25: return {}
	if not is_finite(exit_bias) or absf(exit_bias)>0.5 or (exit_bias!=0.0 and (mode!="curvature" or phase_m!=0.0)): return {}
	var base: Dictionary=periodic_c2_centerline(loop)
	if base.is_empty(): return {}
	if mode=="center":
		return base if amplitude==0.0 else {}
	var displaced: Array[Vector2]=[]
	var offsets: PackedFloat64Array=PackedFloat64Array()
	for i in range(loop.points_m.size()):
		var frame: Dictionary=station_frame(loop,float(loop.stations_m[i]),support_m)
		if frame.is_empty(): return {}
		var k: float=float(frame.curvature)
		var response_k: float=k
		if phase_m!=0.0:
			var shifted: Dictionary=station_frame(loop,float(loop.stations_m[i])+phase_m,support_m)
			if shifted.is_empty(): return {}
			response_k=float(shifted.curvature)
		# Only the response is shifted, never the local normal or source station.
		var offset: float=amplitude if mode=="constant" else amplitude*tanh(30.0*response_k)
		if exit_bias!=0.0:
			var weight: float=corner_exit_weight(loop,float(loop.stations_m[i]),support_m)
			if weight<0.0: return {}
			offset*=1.0+exit_bias*weight
		if not is_finite(offset) or 1.0-k*offset<=0.0: return {}
		var p: Vector2=loop.points_m[i]
		var normal: Vector2=frame.normal
		displaced.append(p+normal*offset)
		offsets.append(offset)
	var candidate_loop: Dictionary={"points_m":displaced,"stations_m":loop.stations_m,"length_m":loop.length_m}
	var candidate: Dictionary=periodic_c2_centerline(candidate_loop)
	if candidate.is_empty(): return {}
	candidate["offsets_m"]=offsets
	candidate["candidate_mode"]=mode
	candidate["amplitude_m"]=amplitude
	candidate["phase_m"]=phase_m
	candidate["exit_bias"]=exit_bias
	return candidate

# A conservative correspondence-based tube around the source polygon.
# For u in [0,1], the difference from linear source interpolation is a
# cubic Bezier whose control vectors bound its norm by convexity.
# Use the smallest of BOTH estimated half-widths at BOTH endpoints.
# This bounds the whole curve's center displacement in the research tube,
# not the real road boundary, vehicle orientation or swept footprint.
static func source_tube_audit(loop: Dictionary, candidate: Dictionary, car_width: float, edge: float) -> Dictionary:
	if loop.is_empty() or candidate.is_empty() or not is_finite(car_width) or not is_finite(edge) or car_width<=0.0 or edge<0.0: return {}
	if loop.edges.is_empty(): return {"accepted":false,"reason":"unknown_width","sporting_ready":false}
	var n: int=loop.points_m.size()
	if candidate.curves.size()!=n or loop.edges.knots.size()!=n: return {}
	var minimum_slack: float=INF
	var max_displacement: float=0.0
	for i in range(n):
		var j: int=(i+1)%n
		var a: Vector2=loop.points_m[i]
		var b: Vector2=loop.points_m[j]
		var source_a: Dictionary=loop.edges.knots[i]
		var source_b: Dictionary=loop.edges.knots[j]
		var radius: float=minf(minf(float(source_a.left),float(source_a.right)),minf(float(source_b.left),float(source_b.right)))-car_width*0.5-edge
		var curve: Dictionary=candidate.curves[i]
		var origin: Vector2=curve.origin
		var shift: Vector2=origin-a
		var chord: Vector2=b-a
		var distance_bound: float=0.0
		if not is_finite(radius) or curve.control.size()!=4: return {}
		# Scalar arithmetic avoids adding large world coordinates.
		for k in range(4):
			var c: Vector2=curve.control[k]
			var u: float=float(k)/3.0
			var dx: float=float(shift.x)+float(c.x)-float(chord.x)*u
			var dy: float=float(shift.y)+float(c.y)-float(chord.y)*u
			var distance: float=sqrt(dx*dx+dy*dy)+0.00001
			if not is_finite(distance): return {}
			distance_bound=maxf(distance_bound,distance)
		max_displacement=maxf(max_displacement,distance_bound)
		minimum_slack=minf(minimum_slack,radius-distance_bound)
		if distance_bound>radius:
			return {"accepted":false,"reason":"source_tube_width","edge":i,"slack_m":radius-distance_bound,"sporting_ready":false}
	return {"accepted":true,"minimum_slack_m":minimum_slack,"max_displacement_m":max_displacement,"sporting_ready":false}

static func evaluate_lateral_candidate(loop: Dictionary, mode: String, amplitude: float, car_width: float=2.0, edge: float=0.5, phase_m: float=0.0, exit_bias: float=0.0) -> Dictionary:
	var curve: Dictionary=lateral_candidate(loop,mode,amplitude,30.0,phase_m,exit_bias)
	return evaluate_candidate_curve(loop,curve,car_width,edge)

static func evaluate_candidate_curve(loop: Dictionary, curve: Dictionary, car_width: float=2.0, edge: float=0.5) -> Dictionary:
	if curve.is_empty(): return {"accepted":false,"reason":"candidate_geometry","sporting_ready":false}
	var tube: Dictionary=source_tube_audit(loop,curve,car_width,edge)
	if not bool(tube.get("accepted",false)): return {"accepted":false,"reason":tube.get("reason","invalid_tube"),"tube":tube,"sporting_ready":false}
	var joins: Dictionary=cubic_join_audit(curve)
	if joins.is_empty() or float(joins.position_error_m)>=0.001 or float(joins.first_derivative_jump)>=0.00001 or float(joins.second_derivative_jump_per_m)>=0.00001 or float(joins.curvature_jump_per_m)>=0.00001:
		return {"accepted":false,"reason":"candidate_continuity","sporting_ready":false}
	var path: Dictionary=cubic_speed_path(curve,3)
	if not bool(path.get("accepted",false)): return {"accepted":false,"reason":path.get("reason","invalid_speed_path"),"path_diagnostic":path,"sporting_ready":false}
	var levels: Array=[]
	for subdivisions in [2,4]:
		var mesh: Dictionary=refine_fixed_support(path,subdivisions)
		if mesh.is_empty(): return {"accepted":false,"reason":"invalid_refinement","sporting_ready":false}
		var dry: Dictionary=periodic_speed_profile(mesh.segments_m,mesh.node_curvature,85.0,20.0,5.0,12.0,mesh.edge_bounds)
		var wet: Dictionary=periodic_speed_profile(mesh.segments_m,mesh.node_curvature,85.0,12.0,3.0,7.0,mesh.edge_bounds)
		if not bool(dry.get("accepted",false)) or not bool(wet.get("accepted",false)): return {"accepted":false,"reason":"speed_envelope","sporting_ready":false}
		if absf(float(dry.length_m)-float(path.length_m))>=0.000001 or absf(float(wet.length_m)-float(path.length_m))>=0.000001 or float(wet.time_s)<=float(dry.time_s) or float(dry.max_ellipse_squared)>1.0000001 or float(wet.max_ellipse_squared)>1.0000001:
			return {"accepted":false,"reason":"physical_audit","sporting_ready":false}
		levels.append({"subdivisions":subdivisions,"dry_s":dry.time_s,"wet_s":wet.time_s,"dry_usage":dry.max_ellipse_squared,"wet_usage":wet.max_ellipse_squared})
	var dry_error: float=absf(float(levels[1].dry_s)-float(levels[0].dry_s))
	var wet_error: float=absf(float(levels[1].wet_s)-float(levels[0].wet_s))
	var delta: float=maxf(dry_error/float(levels[1].dry_s),wet_error/float(levels[1].wet_s))
	return {"accepted":true,"levels":levels,"dry_error_s":dry_error,"wet_error_s":wet_error,"fine_relative_delta":delta,"resolution_ready":delta<=0.01,"tube":tube,"joins":joins,"length_lower_m":path.length_m,"length_upper_m":path.length_upper_m,"peak_curvature":path.peak_edge_curvature,"sporting_ready":false}

# Only recommend an experimental candidate if its advantage is present
# at both nested resolutions and exceeds both refinement differences
# plus 0.05s. This is a heuristic noise screen, not an error certificate.
static func select_lateral_candidate(candidates: Array, condition: String) -> Dictionary:
	if candidates.is_empty() or not condition in ["dry","wet"]: return {}
	var center: Dictionary=candidates[0]
	if str(center.get("id",""))!="center" or not bool(center.get("accepted",false)) or not bool(center.get("resolution_ready",false)): return {}
	var key: String=condition+"_s"
	var err: String=condition+"_error_s"
	var best: Dictionary=center
	for i in range(1,candidates.size()):
		var candidate: Dictionary=candidates[i]
		if not bool(candidate.get("accepted",false)) or not bool(candidate.get("resolution_ready",false)): continue
		var coarse_gain: float=float(center.levels[0][key])-float(candidate.levels[0][key])
		var fine_gain: float=float(center.levels[1][key])-float(candidate.levels[1][key])
		var guard: float=float(center[err])+float(candidate[err])+0.05
		if minf(coarse_gain,fine_gain)<=guard: continue
		if float(candidate.levels[1][key])<float(best.levels[1][key]): best=candidate
	return {"id":best.id,"time_s":best.levels[1][key],"gain_s":float(center.levels[1][key])-float(best.levels[1][key]),"sporting_ready":false}

# A new phase response must improve on the already selected Stage 17
# candidate, not merely the centreline. Use the unchanged two-resolution
# guard against the incumbent. No forced improvement.
static func select_phase_candidate(incumbent: Dictionary, challengers: Array, condition: String) -> Dictionary:
	if not condition in ["dry","wet"] or not bool(incumbent.get("accepted",false)) or not bool(incumbent.get("resolution_ready",false)): return {}
	var key: String=condition+"_s"
	var err: String=condition+"_error_s"
	var best: Dictionary=incumbent
	for candidate in challengers:
		if not bool(candidate.get("accepted",false)) or not bool(candidate.get("resolution_ready",false)): continue
		var coarse_gain: float=float(incumbent.levels[0][key])-float(candidate.levels[0][key])
		var fine_gain: float=float(incumbent.levels[1][key])-float(candidate.levels[1][key])
		var guard: float=float(incumbent[err])+float(candidate[err])+0.05
		if minf(coarse_gain,fine_gain)<=guard: continue
		if float(candidate.levels[1][key])<float(best.levels[1][key]): best=candidate
	return {"id":best.id,"time_s":best.levels[1][key],"gain_over_incumbent_s":float(incumbent.levels[1][key])-float(best.levels[1][key]),"incumbent_id":incumbent.id,"sporting_ready":false}

# Localized exit response: declining curvature magnitude over a symmetric
# 20m look-around is a geometric proxy, not a certified corner exit.
# Smoothstep suppresses abrupt gain changes and is reflection invariant.
# A constant-radius arc has zero exit weight. No throttle/grip bonus.
static func exit_weight_from_curvature(behind_k: float, ahead_k: float) -> float:
	if not is_finite(behind_k) or not is_finite(ahead_k): return -1.0
	var x: float=clampf(30.0*(absf(behind_k)-absf(ahead_k)),0.0,1.0)
	return x*x*(3.0-2.0*x)

static func corner_exit_weight(loop: Dictionary, s: float, support_m: float) -> float:
	var behind: Dictionary=station_frame(loop,s-20.0,support_m)
	var ahead: Dictionary=station_frame(loop,s+20.0,support_m)
	if behind.is_empty() or ahead.is_empty(): return -1.0
	return exit_weight_from_curvature(float(behind.curvature),float(ahead.curvature))

# A finite local lateral pulse around one station. Plateau +/-20m and
# quintic transitions to zero at +/-60m; smooth periodic seam wrapping.
# This reserves a spatial corridor, not a timed passing maneuver.
static func attack_pulse(s: float, center: float, lap: float) -> float:
	if not is_finite(s) or not is_finite(center) or not is_finite(lap) or lap<=120.0: return -1.0
	var distance: float=absf(fposmod(s-center+lap*0.5,lap)-lap*0.5)
	var u: float=clampf((60.0-distance)/40.0,0.0,1.0)
	return u*u*u*(10.0+u*(-15.0+6.0*u))

static func offensive_candidate(loop: Dictionary, incumbent: Dictionary, center: float, side: int, amplitude: float=2.75) -> Dictionary:
	if loop.is_empty() or incumbent.is_empty() or not side in [-1,1] or not is_finite(amplitude) or amplitude<=0.0 or amplitude>4.0: return {}
	var n: int=loop.points_m.size()
	if incumbent.curves.size()!=n: return {}
	var offsets: PackedFloat64Array=incumbent.get("offsets_m",PackedFloat64Array())
	if not offsets.is_empty() and offsets.size()!=n: return {}
	var points: Array[Vector2]=[]
	var shifted: PackedFloat64Array=PackedFloat64Array()
	for i in range(n):
		var station: float=loop.stations_m[i]
		var pulse: float=attack_pulse(station,center,float(loop.length_m))
		if pulse<0.0: return {}
		var frame: Dictionary=station_frame(loop,station,30.0)
		if frame.is_empty(): return {}
		var offset: float=(0.0 if offsets.is_empty() else offsets[i])+float(side)*amplitude*pulse
		if not is_finite(offset) or 1.0-float(frame.curvature)*offset<=0.0: return {}
		var p: Vector2=loop.points_m[i]
		var normal: Vector2=frame.normal
		points.append(p+normal*offset)
		shifted.append(offset)
	var candidate: Dictionary=periodic_c2_centerline({"points_m":points,"stations_m":loop.stations_m,"length_m":loop.length_m})
	if candidate.is_empty(): return {}
	candidate["offsets_m"]=shifted
	candidate["attack_center_m"]=fposmod(center,float(loop.length_m))
	candidate["attack_side"]=side
	return candidate

# For every source chord touching the hold interval (+/-10m), use ALL
# four control-vector differences projected onto the signed chord normal.
# By convexity the minimum is a lower bound on projected separation at
# equal source parameter throughout those complete cubic edges. This
# intentionally over-tests boundary edges. Not time synchronized and not
# an oriented rectangle/vehicle collision certificate.
static func attack_corridor_audit(loop: Dictionary, incumbent: Dictionary, candidate: Dictionary, center: float, side: int, required_m: float) -> Dictionary:
	if loop.is_empty() or incumbent.is_empty() or candidate.is_empty() or not side in [-1,1] or not is_finite(center) or not is_finite(required_m) or required_m<=0.0: return {}
	var lap: float=float(loop.length_m)
	if lap<=120.0: return {}
	var target: float=fposmod(center,lap)
	var n: int=loop.points_m.size()
	if incumbent.curves.size()!=n or candidate.curves.size()!=n: return {}
	var minimum: float=INF
	var tested: int=0
	for i in range(n):
		var j: int=(i+1)%n
		var s0: float=loop.stations_m[i]
		var s1: float=loop.stations_m[j] if j!=0 else lap
		var intersects: bool=false
		for shift in [-lap,0.0,lap]:
			if s0+shift<=target+10.0 and s1+shift>=target-10.0: intersects=true
		if not intersects: continue
		var a: Vector2=loop.points_m[i]
		var b: Vector2=loop.points_m[j]
		var dx: float=float(b.x)-float(a.x)
		var dy: float=float(b.y)-float(a.y)
		var length: float=sqrt(dx*dx+dy*dy)
		if not is_finite(length) or length<=0.0: return {}
		var old: Dictionary=incumbent.curves[i]
		var new_curve: Dictionary=candidate.curves[i]
		var old_origin: Vector2=old.origin
		var new_origin: Vector2=new_curve.origin
		for k in range(4):
			var old_p: Vector2=old.control[k]
			var new_p: Vector2=new_curve.control[k]
			var x: float=float(new_origin.x)-float(old_origin.x)+float(new_p.x)-float(old_p.x)
			var y: float=float(new_origin.y)-float(old_origin.y)+float(new_p.y)-float(old_p.y)
			var separation: float=float(side)*(-dy*x+dx*y)/length-0.00001
			if not is_finite(separation): return {}
			minimum=minf(minimum,separation)
		tested+=1
	if tested==0: return {}
	return {"accepted":minimum>=required_m,"minimum_projected_separation_m":minimum,"required_m":required_m,"tested_edges":tested,"same_station_only":true,"sporting_ready":false}

static func evaluate_offensive_candidate(loop: Dictionary, incumbent: Dictionary, center: float, side: int) -> Dictionary:
	var candidate: Dictionary=offensive_candidate(loop,incumbent,center,side)
	if candidate.is_empty(): return {"accepted":false,"reason":"candidate_geometry","sporting_ready":false}
	var tube: Dictionary=source_tube_audit(loop,candidate,2.0,0.5)
	if not bool(tube.get("accepted",false)): return {"accepted":false,"reason":tube.get("reason","invalid_tube"),"tube":tube,"sporting_ready":false}
	var corridor: Dictionary=attack_corridor_audit(loop,incumbent,candidate,center,side,2.5)
	if corridor.is_empty(): return {"accepted":false,"reason":"invalid_corridor","sporting_ready":false}
	if not bool(corridor.accepted): return {"accepted":false,"reason":"insufficient_projected_separation","corridor":corridor,"sporting_ready":false}
	var result: Dictionary=evaluate_candidate_curve(loop,candidate)
	result["corridor"]=corridor
	return result

# Stage 21: reserve two alternative spatial lanes. Defense uses the local
# inside of the supported bend; attacker gets the opposite lane. Split
# the separation between both cars instead of assuming a stationary
# center-line rival. The geometry check is deliberately NOT a timed duel.
static func defensive_pair(loop: Dictionary, incumbent: Dictionary, center: float, inside_side: int, defender_shift: float) -> Dictionary:
	if not inside_side in [-1,1] or not is_finite(defender_shift) or defender_shift<=0.0 or defender_shift>=2.75: return {}
	var defender: Dictionary=offensive_candidate(loop,incumbent,center,inside_side,defender_shift)
	var rival: Dictionary=offensive_candidate(loop,incumbent,center,-inside_side,2.75-defender_shift)
	if defender.is_empty() or rival.is_empty(): return {"accepted":false,"reason":"candidate_geometry","sporting_ready":false}
	var defender_tube: Dictionary=source_tube_audit(loop,defender,2.0,0.5)
	var rival_tube: Dictionary=source_tube_audit(loop,rival,2.0,0.5)
	if defender_tube.is_empty() or rival_tube.is_empty(): return {"accepted":false,"reason":"invalid_tube","sporting_ready":false}
	if not bool(defender_tube.get("accepted",false)): return {"accepted":false,"reason":defender_tube.get("reason","invalid_tube"),"blocked_car":"defender","tube":defender_tube,"sporting_ready":false}
	if not bool(rival_tube.get("accepted",false)): return {"accepted":false,"reason":rival_tube.get("reason","invalid_tube"),"blocked_car":"rival","tube":rival_tube,"sporting_ready":false}
	var separation: Dictionary=attack_corridor_audit(loop,rival,defender,center,inside_side,2.5)
	if separation.is_empty(): return {"accepted":false,"reason":"invalid_corridor","sporting_ready":false}
	if not bool(separation.accepted): return {"accepted":false,"reason":"insufficient_projected_separation","corridor":separation,"sporting_ready":false}
	var defender_result: Dictionary=evaluate_candidate_curve(loop,defender)
	var rival_result: Dictionary=evaluate_candidate_curve(loop,rival)
	if not bool(defender_result.get("accepted",false)) or not bool(rival_result.get("accepted",false)):
		return {"accepted":false,"reason":"pair_physical_audit","defender":defender_result,"rival":rival_result,"sporting_ready":false}
	return {"accepted":true,"resolution_ready":bool(defender_result.resolution_ready) and bool(rival_result.resolution_ready),"defender":defender_result,"rival":rival_result,"corridor":separation,"defender_shift_m":defender_shift,"rival_shift_m":2.75-defender_shift,"inside_side":inside_side,"same_station_only":true,"sporting_ready":false}

# Stage 22: time law for a fixed candidate. Use the existing conservative
# lower arc-length mesh and periodic speed envelope. Uniform parameter
# within each source edge is an approximation to true arc length, not a
# calibrated dynamics integrator. Bound actual world motion of THIS law
# using the original cubic derivative hull and numerical curvature bounds.
static func timed_candidate(loop: Dictionary, curve: Dictionary, condition: String, maximum_mps: float=85.0) -> Dictionary:
	if loop.is_empty() or curve.is_empty() or not condition in ["dry","wet"]: return {}
	var path: Dictionary=cubic_speed_path(curve,3)
	if not bool(path.get("accepted",false)): return {}
	var mesh: Dictionary=refine_fixed_support(path,4)
	if mesh.is_empty(): return {}
	var wet: bool=condition=="wet"
	var profile: Dictionary=periodic_speed_profile(mesh.segments_m,mesh.node_curvature,maximum_mps,12.0 if wet else 20.0,3.0 if wet else 5.0,7.0 if wet else 12.0,mesh.edge_bounds)
	if not bool(profile.get("accepted",false)): return {}
	var times: PackedFloat64Array=PackedFloat64Array([0.0])
	var stations: PackedFloat64Array=PackedFloat64Array([0.0])
	var speed: PackedFloat64Array=profile.speed_mps
	var ratio: float=0.0
	var peak: float=0.0
	for i in range(curve.curves.size()):
		var edge: Dictionary=curve.curves[i]
		for j in range(3):
			var a: Vector2=edge.control[j]
			var b: Vector2=edge.control[j+1]
			var dx: float=float(b.x)-float(a.x)
			var dy: float=float(b.y)-float(a.y)
			ratio=maxf(ratio,3.0*sqrt(dx*dx+dy*dy)/float(path.segments_m[i]))
		peak=maxf(peak,float(path.edge_bounds[i]))
		var next_station: float=float(loop.length_m) if i+1==curve.curves.size() else float(loop.stations_m[i+1])
		for j in range(4):
			var index: int=i*4+j
			var dt: float=2.0*mesh.segments_m[index]/(speed[index]+speed[(index+1)%speed.size()])
			if not is_finite(dt) or dt<=0.0: return {}
			times.append(times[-1]+dt)
			stations.append(lerpf(float(loop.stations_m[i]),next_station,float(j+1)/4.0))
	if absf(times[-1]-float(profile.time_s))>0.000001 or not is_finite(ratio) or ratio<=0.0: return {}
	var motion: float=ratio*maximum_mps*(1.0+0.000000001)
	return {"curve":curve,"times":times,"stations":stations,"distances":mesh.segments_m,"speed":speed,"lap_m":loop.length_m,"period_s":times[-1],"motion_upper_mps":motion,"turn_upper_radps":motion*peak,"condition":condition,"sporting_ready":false}

static func _clock_index(values: PackedFloat64Array, value: float) -> int:
	var lo: int=0
	var hi: int=values.size()-1
	while hi-lo>1:
		var mid: int=(lo+hi)/2
		if values[mid]<=value: lo=mid
		else: hi=mid
	return lo

static func station_clock_time(clock: Dictionary, station: float) -> float:
	if clock.is_empty() or not is_finite(station): return INF
	var lap: float=clock.lap_m
	var cycle: float=floor(station/lap)
	var s: float=fposmod(station,lap)
	var stations: PackedFloat64Array=clock.stations
	var times: PackedFloat64Array=clock.times
	var speed: PackedFloat64Array=clock.speed
	var i: int=_clock_index(stations,s)
	var frac: float=clampf((s-stations[i])/(stations[i+1]-stations[i]),0.0,1.0)
	var v0: float=speed[i]
	var v1: float=speed[(i+1)%speed.size()]
	var v: float=sqrt(lerpf(v0*v0,v1*v1,frac))
	return cycle*float(clock.period_s)+times[i]+2.0*float(clock.distances[i])*frac/(v0+v)

# Evaluate original cubic position and tangent in scalar Float64.
static func timed_pose(clock: Dictionary, absolute_time: float) -> Dictionary:
	if clock.is_empty() or not is_finite(absolute_time): return {}
	var period: float=clock.period_s
	var cycle: float=floor(absolute_time/period)
	var local: float=fposmod(absolute_time,period)
	var times: PackedFloat64Array=clock.times
	var stations: PackedFloat64Array=clock.stations
	var speed: PackedFloat64Array=clock.speed
	var i: int=_clock_index(times,local)
	var dt: float=local-times[i]
	var duration: float=times[i+1]-times[i]
	var v0: float=speed[i]
	var v1: float=speed[(i+1)%speed.size()]
	var frac: float=clampf((v0*dt+0.5*(v1-v0)/duration*dt*dt)/float(clock.distances[i]),0.0,1.0)
	var curve_index: int=i/4
	var u: float=(float(i%4)+frac)/4.0
	var v: float=1.0-u
	var edge: Dictionary=clock.curve.curves[curve_index]
	var a: Vector2=edge.control[0]
	var b: Vector2=edge.control[1]
	var c: Vector2=edge.control[2]
	var d: Vector2=edge.control[3]
	var origin: Vector2=edge.origin
	var x: float=float(origin.x)+v*v*v*float(a.x)+3.0*v*v*u*float(b.x)+3.0*v*u*u*float(c.x)+u*u*u*float(d.x)
	var y: float=float(origin.y)+v*v*v*float(a.y)+3.0*v*v*u*float(b.y)+3.0*v*u*u*float(c.y)+u*u*u*float(d.y)
	var dx: float=3.0*(v*v*(float(b.x)-float(a.x))+2.0*v*u*(float(c.x)-float(b.x))+u*u*(float(d.x)-float(c.x)))
	var dy: float=3.0*(v*v*(float(b.y)-float(a.y))+2.0*v*u*(float(c.y)-float(b.y))+u*u*(float(d.y)-float(c.y)))
	var norm: float=sqrt(dx*dx+dy*dy)
	if not is_finite(norm) or norm<=0.0000001: return {}
	return {"x":x,"y":y,"tx":dx/norm,"ty":dy/norm,"s":cycle*float(clock.lap_m)+lerpf(stations[i],stations[i+1],frac),"speed_mps":lerpf(v0,v1,dt/duration)}

# Fixed illustrative 5x2m bodies; positive SAT gap along any axis is a
# separating projection with 0.5m margin. A nonpositive value is a veto,
# not a claim of an actual collision. The actual game cars are not yet
# mapped to this research geometry.
static func _body_extent(p: Dictionary, ax: float, ay: float) -> float:
	return 2.5*absf(float(p.tx)*ax+float(p.ty)*ay)+absf(-float(p.ty)*ax+float(p.tx)*ay)

static func oriented_margin(a: Dictionary, b: Dictionary) -> float:
	if a.is_empty() or b.is_empty(): return -INF
	var dx: float=float(b.x)-float(a.x)
	var dy: float=float(b.y)-float(a.y)
	var gap: float=-INF
	for p in [a,b]:
		for axis in [[float(p.tx),float(p.ty)],[-float(p.ty),float(p.tx)]]:
			var ax: float=axis[0]
			var ay: float=axis[1]
			gap=maxf(gap,absf(dx*ax+dy*ay)-_body_extent(a,ax,ay)-_body_extent(b,ax,ay)-0.5)
	return gap

# Conservative fixed-axis projection certificate for each synchronized
# interval: center motion and rotation support-function change bounded
# from midpoint. Bisect ambiguous intervals. No discrete-only clearance.
# Curvature and motion bounds are numerical, not formal interval proofs.
static func _timed_interval(a: Dictionary, b: Dictionary, start_a: float, start_b: float, lo: float, hi: float, depth: int) -> Dictionary:
	var mid: float=(lo+hi)*0.5
	var pa: Dictionary=timed_pose(a,start_a+mid)
	var pb: Dictionary=timed_pose(b,start_b+mid)
	if pa.is_empty() or pb.is_empty(): return {"safe":false,"reason":"invalid_pose","t_s":mid}
	var gap: float=oriented_margin(pa,pb)
	if not is_finite(gap): return {"safe":false,"reason":"invalid_pose","t_s":mid}
	if gap<=0.0: return {"safe":false,"reason":"body_margin_veto","t_s":mid,"margin_m":gap}
	# Euclidean center motion plus support variation <= (half length+
	# half width)*angular change. Include numerical join allowance for
	# stored Vector2 endpoints and tangents at source knots.
	var allowance: float=(float(a.motion_upper_mps)+float(b.motion_upper_mps)+3.5*(float(a.turn_upper_radps)+float(b.turn_upper_radps)))*(hi-lo)*0.5+0.001
	if gap>allowance: return {"safe":true,"lower_margin_m":gap-allowance,"intervals":1}
	if depth>=8: return {"safe":false,"reason":"clearance_not_certified","t_s":mid,"margin_m":gap}
	var left: Dictionary=_timed_interval(a,b,start_a,start_b,lo,mid,depth+1)
	if not bool(left.safe): return left
	var right: Dictionary=_timed_interval(a,b,start_a,start_b,mid,hi,depth+1)
	if not bool(right.safe): return right
	return {"safe":true,"lower_margin_m":minf(float(left.lower_margin_m),float(right.lower_margin_m)),"intervals":int(left.intervals)+int(right.intervals)}

static func predictive_duel(defender: Dictionary, attacker: Dictionary, defender_station: float, attacker_station: float, horizon_s: float=8.0) -> Dictionary:
	if defender.is_empty() or attacker.is_empty() or not is_finite(horizon_s) or horizon_s<=0.0 or horizon_s>15.0 or not is_finite(defender_station) or not is_finite(attacker_station) or absf(float(defender.lap_m)-float(attacker.lap_m))>0.000001: return {}
	var ta: float=station_clock_time(defender,defender_station)
	var tb: float=station_clock_time(attacker,attacker_station)
	if not is_finite(ta) or not is_finite(tb): return {}
	var initial_a: Dictionary=timed_pose(defender,ta)
	var initial_b: Dictionary=timed_pose(attacker,tb)
	if initial_a.is_empty() or initial_b.is_empty(): return {}
	var initial_gap: float=float(initial_b.s)-float(initial_a.s)
	if absf(initial_gap-(attacker_station-defender_station))>0.000001: return {}
	if oriented_margin(initial_a,initial_b)<=0.0:
		return {"accepted":false,"reason":"initial_body_margin_veto","t_s":0.0,"sporting_ready":false}
	var lo: float=0.0
	var intervals: int=0
	var min_margin: float=INF
	while lo<horizon_s-0.0000000001:
		var hi: float=minf(horizon_s,lo+0.1)
		var proof: Dictionary=_timed_interval(defender,attacker,ta,tb,lo,hi,0)
		if not bool(proof.safe):
			proof["accepted"]=false
			proof["sporting_ready"]=false
			return proof
		intervals+=int(proof.intervals)
		min_margin=minf(min_margin,float(proof.lower_margin_m))
		lo=hi
	var a: Dictionary=timed_pose(defender,ta+horizon_s)
	var b: Dictionary=timed_pose(attacker,tb+horizon_s)
	if a.is_empty() or b.is_empty(): return {}
	var final_gap: float=float(b.s)-float(a.s)
	var ax: float=a.tx
	var ay: float=a.ty
	var clearance: float=(float(b.x)-float(a.x))*ax+(float(b.y)-float(a.y))*ay-_body_extent(a,ax,ay)-_body_extent(b,ax,ay)-0.5
	var passed: bool=initial_gap<=-5.5 and final_gap>=5.5 and clearance>0.0
	return {"accepted":true,"outcome":"projected_clearance" if passed else "no_clearance","initial_relative_m":initial_gap,"final_relative_m":final_gap,"forward_body_clearance_m":clearance,"minimum_margin_lower_m":min_margin,"certified_intervals":intervals,"horizon_s":horizon_s,"sporting_ready":false}

# Stage 23: opposing entry/exit pulses, with crossing at the nominal
# source station. This is a predefined laboratory path pair, not a
# driver decision or induced mistake. Both cars retain the same limits.
# Stage 27: retain the original pulse up to +60m; extend its flat
# exit support by 40m, then use the identical quintic taper.
static func extended_switchback_exit(s: float, center: float, lap: float) -> float:
	if not is_finite(s) or not is_finite(center) or not is_finite(lap) or lap<=280.0: return -1.0
	var relative: float=fposmod(s-center+lap*0.5,lap)-lap*0.5
	if relative<=60.0: return attack_pulse(s,center+40.0,lap)
	if relative<=100.0: return 1.0
	if relative>=140.0: return 0.0
	var u: float=(140.0-relative)/40.0
	return u*u*u*(10.0+u*(-15.0+6.0*u))

static func switchback_curve(loop: Dictionary, incumbent: Dictionary, center: float, side: int, extended_exit: bool=false) -> Dictionary:
	if loop.is_empty() or incumbent.is_empty() or not side in [-1,1] or not is_finite(center): return {}
	var n: int=loop.points_m.size()
	if incumbent.curves.size()!=n: return {}
	var offsets: PackedFloat64Array=incumbent.get("offsets_m",PackedFloat64Array())
	if not offsets.is_empty() and offsets.size()!=n: return {}
	var points: Array[Vector2]=[]
	var shifted: PackedFloat64Array=PackedFloat64Array()
	for i in range(n):
		var station: float=loop.stations_m[i]
		var entry: float=attack_pulse(station,center-40.0,float(loop.length_m))
		var exit: float=attack_pulse(station,center+40.0,float(loop.length_m))
		if extended_exit:
			exit=extended_switchback_exit(station,center,float(loop.length_m))
		var frame: Dictionary=station_frame(loop,station,30.0)
		if entry<0.0 or exit<0.0 or frame.is_empty(): return {}
		var offset: float=(0.0 if offsets.is_empty() else offsets[i])+float(side)*1.375*(entry-exit)
		if not is_finite(offset) or 1.0-float(frame.curvature)*offset<=0.0: return {}
		var p: Vector2=loop.points_m[i]
		var normal: Vector2=frame.normal
		points.append(p+normal*offset)
		shifted.append(offset)
	var result: Dictionary=periodic_c2_centerline({"points_m":points,"stations_m":loop.stations_m,"length_m":loop.length_m})
	if result.is_empty(): return {}
	result["offsets_m"]=shifted
	return result

static func _rear_projection(a: Dictionary,b: Dictionary) -> float:
	var ax: float=a.tx
	var ay: float=a.ty
	return (float(a.x)-float(b.x))*ax+(float(a.y)-float(b.y))*ay-_body_extent(a,ax,ay)-_body_extent(b,ax,ay)-0.5

# Bound rear projection over the whole witness interval, including the
# rotation of the defender's longitudinal axis. Fail closed on ambiguity.
static func _rear_interval(a: Dictionary,b: Dictionary,ta: float,tb: float,lo: float,hi: float,depth: int=0) -> bool:
	var mid: float=(lo+hi)*0.5
	var pa: Dictionary=timed_pose(a,ta+mid)
	var pb: Dictionary=timed_pose(b,tb+mid)
	if pa.is_empty() or pb.is_empty(): return false
	var gap: float=_rear_projection(pa,pb)
	if not is_finite(gap) or gap<=0.0: return false
	var dx: float=float(pa.x)-float(pb.x)
	var dy: float=float(pa.y)-float(pb.y)
	var distance: float=sqrt(dx*dx+dy*dy)
	var half: float=(hi-lo)*0.5
	var movement: float=(float(a.motion_upper_mps)+float(b.motion_upper_mps))*half
	var allowance: float=movement+distance*float(a.turn_upper_radps)*half+3.5*(float(a.turn_upper_radps)+float(b.turn_upper_radps))*half+0.001
	if gap>allowance: return true
	if depth>=8: return false
	return _rear_interval(a,b,ta,tb,lo,mid,depth+1) and _rear_interval(a,b,ta,tb,mid,hi,depth+1)

# Ordered witness classifier, separate from the continuous collision
# audit. A crossing requires an outside-to-inside sign change while
# fully behind throughout the intervening interval; then an exit overlap.
# A side change alone cannot count as a completed pass.
static func switchback_witness(events: Array, projected_clearance: bool) -> Dictionary:
	var stage: int=0
	var previous: float=-INF
	var crossing: float=-1.0
	var overlap: float=-1.0
	for event in events:
		var now: float=float(event.t_s)
		if not is_finite(now) or now<=previous: return {}
		previous=now
		if stage==1:
			if not bool(event.rear) or not bool(event.rear_interval):
				stage=0
			elif bool(event.inside):
				stage=2
				crossing=now
		if stage>=2 and bool(event.outside):
			stage=0
			crossing=-1.0
			overlap=-1.0
		if stage==0 and bool(event.outside) and bool(event.rear):
			stage=1
		if stage==2 and bool(event.exit_overlap) and now>crossing:
			stage=3
			overlap=now
	return {"cross_behind":stage>=2,"exit_overlap":stage>=3,"crossing_witness_s":crossing,"overlap_witness_s":overlap,"completed":stage>=3 and projected_clearance,"sporting_ready":false}

static func switchback_prediction(defender: Dictionary, attacker: Dictionary, target: float, inside_side: int, gap_m: float, horizon_s: float=8.0) -> Dictionary:
	return switchback_prediction_at(defender,attacker,target,inside_side,target-60.0,gap_m,horizon_s)

# Stage 34: identical witness/certification with explicit shared start.
static func switchback_prediction_at(defender: Dictionary, attacker: Dictionary, target: float, inside_side: int, defender_station: float, gap_m: float, horizon_s: float=8.0) -> Dictionary:
	if not inside_side in [-1,1] or not is_finite(target) or not is_finite(defender_station) or not is_finite(gap_m) or gap_m<5.5: return {}
	var ds: float=defender_station
	var ats: float=ds-gap_m
	var result: Dictionary=predictive_duel(defender,attacker,ds,ats,horizon_s)
	if not bool(result.get("accepted",false)): return result
	var ta: float=station_clock_time(defender,ds)
	var tb: float=station_clock_time(attacker,ats)
	var events: Array=[]
	var previous: float=0.0
	for i in range(int(ceil(horizon_s/0.1))+1):
		var now: float=minf(float(i)*0.1,horizon_s)
		var a: Dictionary=timed_pose(defender,ta+now)
		var b: Dictionary=timed_pose(attacker,tb+now)
		if a.is_empty() or b.is_empty(): return {}
		var dx: float=float(b.x)-float(a.x)
		var dy: float=float(b.y)-float(a.y)
		var lateral: float=float(inside_side)*(-float(a.ty)*dx+float(a.tx)*dy)
		var along: float=dx*float(a.tx)+dy*float(a.ty)
		var extent: float=_body_extent(a,float(a.tx),float(a.ty))+_body_extent(b,float(a.tx),float(a.ty))
		var in_zone: bool=float(b.s)>=target-80.0 and float(b.s)<=target+80.0
		var rear: bool=_rear_projection(a,b)>0.0 and float(b.s)<float(a.s)
		var rear_interval: bool=false
		if i>0 and rear and bool(events[-1].rear):
			rear_interval=_rear_interval(defender,attacker,ta,tb,previous,now)
		events.append({"t_s":now,"outside":in_zone and lateral<=-0.5,"inside":in_zone and lateral>=0.5,"rear":rear,"rear_interval":rear_interval,"exit_overlap":in_zone and float(b.s)>=target and lateral>=0.5 and absf(along)<=extent})
		previous=now
	var witness: Dictionary=switchback_witness(events,str(result.outcome)=="projected_clearance")
	if witness.is_empty(): return {}
	result["switchback"]=witness
	return result


# Stage 24: reverse roles in an already audited pair of corridors.
# Sampled inside-overlap witnesses are diagnostic only; the unchanged
# continuous oriented-body interval audit remains mandatory.
static func inside_prediction(defender: Dictionary, attacker: Dictionary, target: float, inside_side: int, defender_station: float, gap_m: float, horizon_s: float=8.0) -> Dictionary:
	if not inside_side in [-1,1] or not is_finite(target) or not is_finite(gap_m) or gap_m<5.5: return {}
	var result: Dictionary=predictive_duel(defender,attacker,defender_station,defender_station-gap_m,horizon_s)
	if not bool(result.get("accepted",false)): return result
	var ta: float=station_clock_time(defender,defender_station)
	var tb: float=station_clock_time(attacker,defender_station-gap_m)
	var first_inside: float=-1.0
	var other_overlap: bool=false
	for i in range(int(ceil(horizon_s/0.1))+1):
		var now: float=minf(float(i)*0.1,horizon_s)
		var a: Dictionary=timed_pose(defender,ta+now)
		var b: Dictionary=timed_pose(attacker,tb+now)
		if a.is_empty() or b.is_empty(): return {}
		var dx: float=float(b.x)-float(a.x)
		var dy: float=float(b.y)-float(a.y)
		var along: float=dx*float(a.tx)+dy*float(a.ty)
		var lateral: float=float(inside_side)*(-float(a.ty)*dx+float(a.tx)*dy)
		var extent: float=_body_extent(a,float(a.tx),float(a.ty))+_body_extent(b,float(a.tx),float(a.ty))
		var in_zone: bool=absf(float(a.s)-target)<=60.0 and absf(float(b.s)-target)<=60.0
		if absf(along)<=extent:
			if in_zone and lateral>=0.5:
				if first_inside<0.0: first_inside=now
			else:
				other_overlap=true
	result["inside_witness"]={"inside_overlap":first_inside>=0.0,"first_inside_overlap_s":first_inside,"other_overlap":other_overlap,"completed":first_inside>=0.0 and not other_overlap and str(result.outcome)=="projected_clearance","sporting_ready":false}
	return result


# Stage 25: opposite side of the fixed corner. Reuse Stage 24's
# signed projection and full interval audit, without changing its API.
static func outside_prediction(defender: Dictionary, attacker: Dictionary, target: float, inside_side: int, defender_station: float, gap_m: float, horizon_s: float=8.0) -> Dictionary:
	if not inside_side in [-1,1]: return {}
	var result: Dictionary=inside_prediction(defender,attacker,target,-inside_side,defender_station,gap_m,horizon_s)
	if not bool(result.get("accepted",false)): return result
	var witness: Dictionary=result.get("inside_witness",{})
	if witness.is_empty(): return {}
	result.erase("inside_witness")
	result["outside_witness"]={"outside_overlap":witness.inside_overlap,"first_outside_overlap_s":witness.first_inside_overlap_s,"other_overlap":witness.other_overlap,"completed":witness.completed,"sporting_ready":false}
	return result


# Stage 26: read the actual piecewise braking schedule from the existing
# feasible clock. Select the largest complete speed-loss run in a fixed
# approach zone. No speed, grip, brake or geometry changes.
static func braking_run(clock: Dictionary,target: float) -> Dictionary:
	if clock.is_empty() or not is_finite(target): return {}
	var stations: PackedFloat64Array=clock.stations
	var speed: PackedFloat64Array=clock.speed
	var distances: PackedFloat64Array=clock.distances
	var n: int=speed.size()
	var lap: float=clock.lap_m
	if n<3 or stations.size()!=n+1 or distances.size()!=n or not is_finite(lap) or lap<=150.0: return {}
	var lower: float=target-120.0
	var upper: float=target+30.0
	var cycle: int=floori(lower/lap)
	var first: int=_clock_index(stations,fposmod(lower,lap))
	var active: bool=false
	var onset: float=0.0
	var entry_speed: float=0.0
	var peak: float=0.0
	var best: Dictionary={"available":false}
	# Include one preceding edge to detect a run already underway at
	# the search boundary, and an edge after the zone to close the run.
	for j in range(first-1,first+n+2):
		var i: int=posmod(j,n)
		var lap_index: int=cycle+floori(float(j)/float(n))
		var s0: float=stations[i]+float(lap_index)*lap
		var s1: float=stations[i+1]+float(lap_index)*lap
		var v0: float=speed[i]
		var v1: float=speed[(i+1)%n]
		if not is_finite(v0) or not is_finite(v1) or v0<0.0 or v1<0.0 or not is_finite(distances[i]) or distances[i]<=0.0: return {}
		var decel: float=(v0*v0-v1*v1)/(2.0*distances[i])
		if not is_finite(decel): return {}
		if decel>0.05:
			if not active:
				active=true
				onset=s0
				entry_speed=v0
				peak=0.0
			peak=maxf(peak,decel)
		elif active:
			var loss: float=entry_speed-v0
			if onset>=lower and onset<target and s0<=upper and loss>float(best.get("speed_loss_mps",0.0)):
				best={"available":true,"onset_m":onset,"end_m":s0,"entry_mps":entry_speed,"exit_mps":v0,"speed_loss_mps":loss,"peak_decel_mps2":peak}
			active=false
		if s1>upper and not active: break
	return best

# Conservative sampled order predicate; a late braking witness is not
# itself an overtaking event. Explicit numerical thresholds are research
# choices, not calibrated driver behavior or sporting rules.
static func late_brake_order(station_delay: float,time_delay: float,closing_gain: float,defender_time: float,attacker_time: float,horizon: float) -> bool:
	for v in [station_delay,time_delay,closing_gain,defender_time,attacker_time,horizon]:
		if not is_finite(float(v)): return false
	return defender_time>=0.0 and attacker_time<=horizon and station_delay>=1.0 and time_delay>=0.1 and closing_gain>=0.5 and attacker_time>defender_time

static func divebomb_prediction(defender: Dictionary,attacker: Dictionary,target: float,inside_side: int,defender_station: float,gap_m: float,horizon_s: float=8.0) -> Dictionary:
	var result: Dictionary=inside_prediction(defender,attacker,target,inside_side,defender_station,gap_m,horizon_s)
	if result.is_empty(): return {}
	var da: Dictionary=braking_run(defender,target)
	var aa: Dictionary=braking_run(attacker,target)
	if da.is_empty() or aa.is_empty(): return {}
	var witness: Dictionary={"defender_brake":da,"attacker_brake":aa,"late_closing":false,"ordered_inside_overlap":false,"completed":false,"sporting_ready":false}
	if bool(da.available) and bool(aa.available):
		var limit: float=7.0 if str(defender.condition)=="wet" else 12.0
		if str(defender.condition)!=str(attacker.condition) or float(da.peak_decel_mps2)>limit+0.000001 or float(aa.peak_decel_mps2)>limit+0.000001: return {}
		var td0: float=station_clock_time(defender,defender_station)
		var ta0: float=station_clock_time(attacker,defender_station-gap_m)
		var td: float=station_clock_time(defender,float(da.onset_m))-td0
		var ta: float=station_clock_time(attacker,float(aa.onset_m))-ta0
		var station_delay: float=float(aa.onset_m)-float(da.onset_m)
		witness["defender_onset_s"]=td
		witness["attacker_onset_s"]=ta
		witness["station_delay_m"]=station_delay
		witness["time_delay_s"]=ta-td
		if td>=0.0 and ta>td and ta<=horizon_s:
			var d0: Dictionary=timed_pose(defender,td0+td)
			var a0: Dictionary=timed_pose(attacker,ta0+td)
			var d1: Dictionary=timed_pose(defender,td0+ta)
			var a1: Dictionary=timed_pose(attacker,ta0+ta)
			if d0.is_empty() or a0.is_empty() or d1.is_empty() or a1.is_empty(): return {}
			var gain: float=(float(a1.s)-float(d1.s))-(float(a0.s)-float(d0.s))
			witness["closing_gain_m"]=gain
			witness["late_closing"]=late_brake_order(station_delay,ta-td,gain,td,ta,horizon_s) and float(a0.s)<float(d0.s) and float(a1.s)<float(d1.s)
			var inside: Dictionary=result.get("inside_witness",{})
			witness["ordered_inside_overlap"]=bool(result.get("accepted",false)) and bool(witness.late_closing) and bool(inside.get("inside_overlap",false)) and float(inside.get("first_inside_overlap_s",-1.0))>=ta
			witness["completed"]=bool(witness.ordered_inside_overlap) and bool(inside.get("completed",false))
	result["divebomb_witness"]=witness
	return result


# Stage 28: fixed earlier crossover candidate, same extended exit
# envelope and immutable source, no change to physical limits.
static func cutback_curve(loop: Dictionary,incumbent: Dictionary,target: float,inside_side: int) -> Dictionary:
	if not inside_side in [-1,1] or not is_finite(target): return {}
	return switchback_curve(loop,incumbent,target-10.0,-inside_side,true)

# Additional exit evidence requires station gain after a certified
# behind-crossing, within the unchanged exit witness zone. Completion
# still requires the Stage 23 full-body clearance predicate.
static func cutback_exit_evidence(gain_m: float,start_s: float,end_s: float,horizon_s: float) -> bool:
	return is_finite(gain_m) and is_finite(start_s) and is_finite(end_s) and is_finite(horizon_s) and start_s>=0.0 and end_s>start_s and end_s<=horizon_s and gain_m>=0.5

static func cutback_prediction(defender: Dictionary,attacker: Dictionary,target: float,inside_side: int,gap_m: float,horizon_s: float=8.0) -> Dictionary:
	var result: Dictionary=switchback_prediction(defender,attacker,target,inside_side,gap_m,horizon_s)
	if not bool(result.get("accepted",false)): return result
	var sw: Dictionary=result.get("switchback",{})
	if sw.is_empty(): return {}
	var evidence: Dictionary={"exit_gain_witness":false,"completed":false,"sporting_ready":false}
	if bool(sw.cross_behind):
		var td: float=station_clock_time(defender,target-60.0)
		var ta: float=station_clock_time(attacker,target-60.0-gap_m)
		var start: float=maxf(float(sw.crossing_witness_s),station_clock_time(attacker,target)-ta)
		var end: float=minf(horizon_s,station_clock_time(attacker,target+80.0)-ta)
		if bool(sw.exit_overlap): end=minf(end,float(sw.overlap_witness_s))
		if is_finite(start) and is_finite(end) and start>=0.0 and end>start and end<=horizon_s:
			var a0: Dictionary=timed_pose(defender,td+start)
			var b0: Dictionary=timed_pose(attacker,ta+start)
			var a1: Dictionary=timed_pose(defender,td+end)
			var b1: Dictionary=timed_pose(attacker,ta+end)
			if a0.is_empty() or b0.is_empty() or a1.is_empty() or b1.is_empty(): return {}
			var gain: float=(float(b1.s)-float(a1.s))-(float(b0.s)-float(a0.s))
			evidence["exit_gain_m"]=gain
			evidence["exit_start_s"]=start
			evidence["exit_end_s"]=end
			evidence["exit_gain_witness"]=cutback_exit_evidence(gain,start,end,horizon_s) and float(b0.s)<float(a0.s)
			evidence["completed"]=bool(evidence.exit_gain_witness) and bool(sw.completed)
	result["cutback"]=evidence
	return result


# Stage 29: observational wake model. No changes to the existing
# feasible clocks, forces or speed limits. Parameters are assumptions.
static func clock_curvature_at_station(clock: Dictionary,station: float) -> float:
	if clock.is_empty() or not is_finite(station): return INF
	var lap: float=clock.lap_m
	if not is_finite(lap) or lap<=0.0: return INF
	var stations: PackedFloat64Array=clock.stations
	if stations.size()!=clock.curve.curves.size()*4+1: return INF
	var s: float=fposmod(station,lap)
	var i: int=_clock_index(stations,s)
	var ds: float=stations[i+1]-stations[i]
	if ds<=0.0: return INF
	var u: float=(float(i%4)+clampf((s-stations[i])/ds,0.0,1.0))/4.0
	var edge: Dictionary=clock.curve.curves[i/4]
	return cubic_curvature_float64(edge.control,u)

# Illustrative drag-power reduction, not a speed/acceleration bonus:
# P_saved = 0.5*rho*CdA*v^3*relief. Fade to zero at wake boundaries.
# Straightness, heading, longitudinal body gap and lateral alignment
# must all qualify. No claim of CFD, real-car calibration or dirty air.
static func wake_sample(defender: Dictionary,attacker: Dictionary,kd: float,ka: float) -> Dictionary:
	if defender.is_empty() or attacker.is_empty() or not is_finite(kd) or not is_finite(ka): return {}
	for p in [defender,attacker]:
		for key in ["x","y","tx","ty","speed_mps"]:
			if not p.has(key) or not is_finite(float(p[key])): return {}
		if float(p.speed_mps)<0.0 or absf(float(p.tx)*float(p.tx)+float(p.ty)*float(p.ty)-1.0)>0.000001: return {}
	var ax: float=defender.tx
	var ay: float=defender.ty
	var dx: float=float(defender.x)-float(attacker.x)
	var dy: float=float(defender.y)-float(attacker.y)
	var gap: float=dx*ax+dy*ay-_body_extent(defender,ax,ay)-_body_extent(attacker,ax,ay)
	var lateral: float=absf(-dx*ay+dy*ax)
	var alignment: float=ax*float(attacker.tx)+ay*float(attacker.ty)
	var speed: float=attacker.speed_mps
	var relief: float=0.0
	if gap>3.0 and gap<30.0 and lateral<1.0 and alignment>=cos(deg_to_rad(5.0)) and maxf(absf(kd),absf(ka))<=0.002 and speed>=35.0:
		var longitudinal_weight: float=clampf((gap-3.0)/5.0,0.0,1.0)*clampf((30.0-gap)/22.0,0.0,1.0)
		var lateral_weight: float=1.0-lateral
		relief=0.20*longitudinal_weight*lateral_weight
	var power: float=0.5*1.225*1.0*speed*speed*speed*relief
	if not is_finite(power): return {}
	return {"eligible":relief>0.0,"body_gap_m":gap,"lateral_m":lateral,"drag_relief_fraction":relief,"potential_power_w":power}

# Only compute opportunity after the entire existing duel passes the
# numerical interval audit. Samples and trapezoidal energy are estimates,
# not a continuous wake certificate or causal overtaking demonstration.
static func slipstream_prediction(defender: Dictionary,attacker: Dictionary,defender_station: float,gap_m: float,horizon_s: float=8.0) -> Dictionary:
	if not is_finite(gap_m) or gap_m<5.5: return {}
	var result: Dictionary=predictive_duel(defender,attacker,defender_station,defender_station-gap_m,horizon_s)
	if not bool(result.get("accepted",false)): return result
	var td: float=station_clock_time(defender,defender_station)
	var ta: float=station_clock_time(attacker,defender_station-gap_m)
	var samples: int=0
	var exposure: float=0.0
	var energy: float=0.0
	var peak: float=0.0
	var peak_relief: float=0.0
	var first: float=-1.0
	var last: float=-1.0
	var previous: float=0.0
	var previous_power: float=0.0
	var previous_eligible: bool=false
	for i in range(int(ceil(horizon_s/0.1))+1):
		var now: float=minf(float(i)*0.1,horizon_s)
		var a: Dictionary=timed_pose(defender,td+now)
		var b: Dictionary=timed_pose(attacker,ta+now)
		if a.is_empty() or b.is_empty(): return {}
		var sample: Dictionary=wake_sample(a,b,clock_curvature_at_station(defender,float(a.s)),clock_curvature_at_station(attacker,float(b.s)))
		if sample.is_empty(): return {}
		var eligible: bool=bool(sample.eligible) and float(b.s)<float(a.s)
		var power: float=float(sample.potential_power_w) if eligible else 0.0
		if eligible:
			samples+=1
			if first<0.0: first=now
			last=now
			peak=maxf(peak,power)
			peak_relief=maxf(peak_relief,float(sample.drag_relief_fraction))
		if i>0 and previous_eligible and eligible:
			exposure+=now-previous
			energy+=(previous_power+power)*0.5*(now-previous)
		previous=now
		previous_eligible=eligible
		previous_power=power
	result["slipstream"]={"eligible_samples":samples,"first_sample_s":first,"last_sample_s":last,"sampled_exposure_s":exposure,"potential_energy_j":energy,"peak_potential_power_w":peak,"peak_drag_relief_fraction":peak_relief,"physics_coupled":false,"completed_due_to_wake":false,"sporting_ready":false}
	return result
