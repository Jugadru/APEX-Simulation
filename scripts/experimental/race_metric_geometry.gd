extends RefCounted
## Research-only geometry; NOT connected to the sporting engine.
## Distances and lateral offsets are SI. Source centreline is schematic
## until replaced by surveyed/georeferenced track coordinates.
const Space = preload("res://scripts/core/race_space_0655.gd")

static func build(track: Dictionary, width_m: float, width_source: String) -> Dictionary:
	var route: Array[Vector2] = Space.route_points(track)
	var lap_m: float = float(track.get("lap_km",0.0))*1000.0
	if route.size()<4 or not is_finite(lap_m) or lap_m<=0.0 or not is_finite(width_m) or width_m<=0.0 or width_source.is_empty(): return {}
	var raw: float=0.0
	for i in range(route.size()): raw+=route[i].distance_to(route[(i+1)%route.size()])
	if raw<=0.0: return {}
	var scale: float=lap_m/raw
	var points: Array[Vector2]=[]
	var distances: PackedFloat64Array=PackedFloat64Array()
	var total: float=0.0
	for i in range(route.size()):
		distances.append(total)
		points.append(route[i]*scale)
		total+=route[i].distance_to(route[(i+1)%route.size()])*scale
	return {"points_m":points,"distances_m":distances,"length_m":total,"declared_length_m":lap_m,"scale":scale,"width_m":width_m,"width_source":width_source,"geometry_quality":"schematic_scaled_not_surveyed"}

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

# Internal consumers accept only profiles constructed by width_profile().
static func edges_at(profile: Dictionary, s: float) -> Vector2:
	if profile.is_empty() or not is_finite(s): return Vector2(-INF,-INF)
	var lap: float=float(profile.lap_m)
	var x: float=fposmod(s,lap)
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
