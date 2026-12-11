extends RefCounted
## Stage39: quantify the actual runtime/metric discrepancy and fail closed.
## This is an audit of prerequisites, NOT sporting homologation.
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
const SAMPLE_COUNT: int=256

# A cyclic arc-length registration hypothesis. This is NOT a verified
# timing-line anchor or a conversion of authoritative vehicle pose.
static func hypothetical_station(progress: float,source_length: float,fit: Dictionary) -> float:
	if not is_finite(progress) or not is_finite(source_length) or source_length<=0.0: return INF
	if not fit.has_all(["source_start_fraction","reversed"]): return INF
	var offset: float=float(fit.source_start_fraction)
	if not is_finite(offset) or offset<0.0 or offset>=1.0: return INF
	return (offset+(-progress if bool(fit.reversed) else progress))*source_length

# Source RMS radius supplies the physical scale for the dimensionless
# similarity residual. Sampled registration residual is neither a local
# road-edge error bound nor a survey accuracy certificate.
static func _radius(loop: Dictionary,count: int) -> float:
	var samples: Array[Vector2]=[]
	var mean: Vector2=Vector2.ZERO
	for i in range(count):
		var p: Vector2=M.station_point(loop,float(loop.length_m)*float(i)/float(count))
		if not p.is_finite(): return INF
		samples.append(p)
		mean+=p
	mean/=float(count)
	var sum: float=0.0
	for p in samples: sum+=(p-mean).length_squared()
	return sqrt(sum/float(count))

static func audit(track: Dictionary,source: Dictionary={}) -> Dictionary:
	var out: Dictionary={"status":"unresolved","code":str(track.get("code","")),"motion_authorized":false,"sporting_ready":false}
	var legacy: Dictionary=M.build_centerline(track)
	var runtime: Dictionary=Space.profile(track)
	if legacy.is_empty() or out.code.is_empty() or not runtime.has("widths"): return out
	var lap: float=float(legacy.declared_length_m)
	var native_length: float=float(runtime.length)
	if not is_finite(lap) or not is_finite(native_length) or native_length<=0.0 or lap<=0.0: return out
	var scale: float=lap/native_length
	# Express the existing longitudinal collision threshold in units of
	# declared lap-progress distance. Do NOT reinterpret race_lane as m.
	out["runtime_length_units"]=native_length
	out["declared_length_m"]=lap
	out["progress_metres_per_runtime_unit"]=scale
	out["runtime_longitudinal_threshold_units"]=Space.LENGTH
	out["runtime_longitudinal_threshold_progress_m"]=float(Space.LENGTH)*scale
	out["runtime_lateral_threshold_units"]=Space.WIDTH
	out["laboratory_longitudinal_threshold_m"]=5.5
	out["runtime_to_lab_longitudinal_ratio"]=float(Space.LENGTH)*scale/5.5
	out["runtime_lane_metric_calibrated"]=false
	out["runtime_metric_pose_verified"]=false
	out["asset_footprints_verified"]=false
	out["elevation_topology_verified"]=false
	out["historical_layout_verified"]=false
	out["timing_line_verified"]=false
	out["direction_verified"]=false
	out["local_widths_verified"]=false
	out["source_id"]=str(legacy.source_id)
	out["source_quality"]=str(legacy.source_quality)
	out["has_metric_reference"]=not source.is_empty()
	var blockers: Array=["schematic_runtime_pose","uncalibrated_lane_units","unverified_asset_footprints","unverified_elevation_topology","unverified_historical_layout","unverified_timing_line","unverified_direction","unverified_local_widths","no_closed_loop_metric_actuation"]
	if source.is_empty():
		blockers.append("missing_metric_reference")
	else:
		if absf(float(source.get("declared_length_m",-1.0))-lap)>0.001: return out
		var source_loop: Dictionary=M.station_loop(source.points_m,source.edges)
		if source_loop.is_empty(): return out
		var coarse: Dictionary=M.alignment(legacy.points_m,source.points_m,128)
		var fine: Dictionary=M.alignment(legacy.points_m,source.points_m,SAMPLE_COUNT)
		if coarse.is_empty() or fine.is_empty(): return out
		var radius: float=_radius(source_loop,SAMPLE_COUNT)
		if not is_finite(radius) or radius<=0.0: return out
		var source_length: float=float(source.length_m)
		var phase_delta: float=absf(fposmod(float(fine.best.source_start_fraction)-float(coarse.best.source_start_fraction)+0.5,1.0)-0.5)
		out["registration"]={"source_length_m":source_length,"source_width_status":source.width_status,"coarse":coarse.best,"fine":fine.best,"fine_samples":SAMPLE_COUNT,"source_rms_radius_m":radius,"sampled_rms_residual_m":float(fine.best.normalized_rms)*radius,"sampled_max_residual_m":float(fine.best.normalized_max)*radius,"phase_shift_difference_m":phase_delta*source_length,"phase_step_m":source_length/float(SAMPLE_COUNT),"direction_hypothesis_agrees":bool(coarse.best.reversed)==bool(fine.best.reversed),"reflection_hypothesis_agrees":bool(coarse.best.reflected)==bool(fine.best.reflected),"hypothetical_start_m":hypothetical_station(0.0,source_length,fine.best),"hypothetical_one_lap_m":hypothetical_station(1.0,source_length,fine.best)}
		blockers.append("registration_is_hypothesis_only")
	out["blockers"]=blockers
	out.status="blocked"
	return out
