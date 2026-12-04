extends SceneTree
const H=preload("res://scripts/experimental/race_historical_recovery_039.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("HISTORICAL_RECOVERY_FAIL ",label)
func _run() -> void:
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var source: Dictionary=manifest.historical_outline_reference
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("historical_outlines.json")))
	check(not directory.is_empty() and raw is Array and raw.size()==20,"all pinned outlines required")
	if not raw is Array or raw.size()!=20:
		quit(1)
		return
	check(manifest.missing==H.CODES,"exact five source gaps preserved")
	var frozen: PackedByteArray=var_to_bytes([manifest,season,raw])
	var reports: Array=[]
	for i in range(season.tracks.size()):
		var track: Dictionary=season.tracks[i]
		if track.code not in H.CODES:
			continue
		var row: Dictionary=raw[i]
		var pinned: Dictionary=source.tracks[i]
		var code: String=track.code
		var points: Array[Vector2]=H.validated_points(track,row,pinned,source)
		check(points.size()==1024,"validated historical points "+code)
		var result: Dictionary=H.compare(track,row,pinned,source)
		check(result.status=="compared" and result.candidates.size()==3,"three fixed resolutions "+code)
		if result.status!="compared":
			continue
		check(not result.metric_reference_available and result.width_status=="unknown" and not result.sporting_ready and not result.motion_authorized,"no width inference or promotion "+code)
		for candidate in result.candidates:
			var shadow: Dictionary=H.shadow_track(track,points,int(candidate.count),str(row.layout))
			check(not shadow.is_empty() and shadow.points.size()==candidate.count and shadow.lap_km==track.lap_km and shadow.laps==track.laps and shadow.base_lap==track.base_lap,"metadata retained "+code+" "+str(candidate.count))
			check(is_finite(float(candidate.normalized_rms)) and candidate.normalized_rms>=0.0 and candidate.normalized_max>=candidate.normalized_rms and candidate.runtime_length_units>0.0,"finite representation residual "+code+" "+str(candidate.count))
			check(not candidate.metric_reference_available and candidate.width_status=="unknown" and not candidate.sporting_ready and not candidate.motion_authorized,"candidate flags "+code+" "+str(candidate.count))
		check(float(result.candidates[2].normalized_rms)<float(result.legacy_normalized_rms),"256 point candidate improves legacy outline agreement "+code)
		var bad: Dictionary=row.duplicate(true)
		bad.layout="wrong-layout"
		check(H.validated_points(track,bad,pinned,source).is_empty(),"wrong historical identity "+code)
		bad=row.duplicate(true)
		bad.width_status="surveyed"
		check(H.validated_points(track,bad,pinned,source).is_empty(),"unsupported width promotion "+code)
		bad=row.duplicate(true)
		bad.direction_verified=true
		check(H.validated_points(track,bad,pinned,source).is_empty(),"unsupported direction promotion "+code)
		bad=row.duplicate(true)
		bad.commit="wrong"
		check(H.validated_points(track,bad,pinned,source).is_empty(),"wrong source revision "+code)
		check(H.compare(track,row,pinned,source)==result,"deterministic comparison "+code)
		reports.append(result)
	check(reports.size()==5,"all five missing source circuits accounted")
	check(var_to_bytes([manifest,season,raw])==frozen,"original calendar and inputs immutable")
	print("METRIC_HISTORICAL_RECOVERY_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"tracks":reports,"metric_reference_count":15,"missing_metric_references":manifest.missing,"sporting_ready":false,"motion_authorized":false}))
	if failures.is_empty(): print("METRIC_HISTORICAL_RECOVERY_PASS")
	quit(0 if failures.is_empty() else 1)
