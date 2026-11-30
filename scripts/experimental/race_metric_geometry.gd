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
