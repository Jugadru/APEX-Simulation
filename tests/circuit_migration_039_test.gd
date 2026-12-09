extends SceneTree
const X=preload("res://scripts/experimental/race_circuit_migration_039.gd")
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("CIRCUIT_MIGRATION_FAIL ",label)
func _run() -> void:
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var original: Dictionary={}
	for track in season.tracks:
		if track.code=="BRA":
			original=track
	var geo: Dictionary=M.import_geojson_reference(FileAccess.get_file_as_string(directory.path_join("br-1940.geojson")),"br-1940","São Paulo",4309.0,str(manifest.geojson_identity_audit.source)+"@"+str(manifest.geojson_identity_audit.commit))
	var wrong: Dictionary=M.import_geojson_reference(FileAccess.get_file_as_string(directory.path_join("br-1977.geojson")),"br-1977","Jacarepaguá",5031.0,"pinned wrong identity control")
	var metric: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join("SaoPaulo.csv")),4309.0,str(manifest.source)+"@"+str(manifest.commit))
	check(not directory.is_empty() and not geo.is_empty() and not wrong.is_empty() and not metric.is_empty(),"all pinned Brazil inputs")
	check(original.get("geometry_source_id","")=="br-1977","legacy wrong identity preserved")
	if original.is_empty() or geo.is_empty() or wrong.is_empty() or metric.is_empty():
		quit(1)
		return
	var snapshot: PackedByteArray=var_to_bytes([season,geo,metric])
	var report: Dictionary=X.compare(original,geo,metric)
	check(report.status=="compared" and report.candidates.size()==3,"all three prespecified resolutions")
	if report.status!="compared":
		quit(1)
		return
	var old: Dictionary=report.legacy.registration
	check(float(old.sampled_rms_residual_m)>100.0,"known legacy registration discrepancy")
	for row in report.candidates:
		check(row.source_id=="br-1940" and float(row.rms_m)<float(old.sampled_rms_residual_m)*0.5,"correct identity materially improves RMS "+str(row.count))
		check(float(row.max_m)<float(old.sampled_max_residual_m) and float(row.max_m)>=float(row.rms_m),"sampled maximum improves "+str(row.count))
		check(not bool(row.motion_authorized) and not bool(row.sporting_ready),"candidate never promoted "+str(row.count))
		var shadow: Dictionary=X.shadow_track(original,geo,int(row.count))
		check(shadow.points.size()==row.count and shadow.laps==original.laps and shadow.lap_km==original.lap_km and shadow.base_lap==original.base_lap,"race metadata retained "+str(row.count))
		var bounds_ok: bool=true
		for p in shadow.points:
			bounds_ok=bounds_ok and float(p[0])>=0.0499 and float(p[0])<=0.9501 and float(p[1])>=0.0499 and float(p[1])<=0.9501
		check(bounds_ok,"schematic viewport bounds "+str(row.count))
	check(X.shadow_track(original,wrong,128).is_empty(),"wrong circuit rejected")
	check(X.shadow_track(original,geo,32).is_empty(),"unsupported resolution rejected")
	check(X.compare(original,geo,metric)==report,"deterministic complete comparison")
	check(var_to_bytes([season,geo,metric])==snapshot,"season and sources unchanged")
	check(not bool(report.motion_authorized) and not bool(report.sporting_ready),"research only")
	print("METRIC_CIRCUIT_MIGRATION_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"legacy_id":original.geometry_source_id,"legacy_rms_m":old.sampled_rms_residual_m,"legacy_max_m":old.sampled_max_residual_m,"candidates":report.candidates,"sporting_ready":false,"motion_authorized":false}))
	if failures.is_empty(): print("METRIC_CIRCUIT_MIGRATION_PASS")
	quit(0 if failures.is_empty() else 1)
