extends SceneTree
const L=preload("res://scripts/experimental/race_lateral_calibration_039.gd")
const M=preload("res://scripts/experimental/race_metric_geometry.gd")
const S=preload("res://scripts/experimental/race_station_registration_039.gd")
const I=preload("res://scripts/experimental/race_integrated_traffic_039.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("LATERAL_CALIBRATION_FAIL ",label)
func near(a: float,b: float) -> bool:
	return is_finite(a) and is_finite(b) and absf(a-b)<0.000000001
func _run() -> void:
	var cal: Dictionary=L.hypothesis(1.0,1)
	var rev: Dictionary=L.hypothesis(1.0,-1)
	var small: Dictionary=F.laboratory_body(5.0,2.0,"synthetic")
	check(not cal.is_empty() and not rev.is_empty(),"both explicit polarities")
	check(near(cal.scale_min,0.9995) and near(cal.scale_max,1.0005),"interval intersection")
	var a: Dictionary=L.audit_offset(cal,2.0,Vector2(4.0,3.0),small)
	check(a.contained and near(a.offset_min_m,1.999) and near(a.offset_max_m,2.001) and near(a.margin_m,0.4989),"independent scalar oracle")
	var b: Dictionary=L.audit_offset(rev,2.0,Vector2(4.0,3.0),small)
	check(not b.contained and near(b.margin_m,-0.5011),"opposite side veto")
	check(L.audit_offset(cal,-2.0,Vector2(3.0,4.0),small).margin_m==a.margin_m,"mirror symmetry")
	check(L.audit_offset(cal,0.0,Vector2(1.5,4.0),small).status=="static_veto","reserve contact veto")
	check(L.audit_offset(cal,0.0,Vector2(4.0,4.0),small).contained,"zero lane valid")
	check(L.audit_offset(cal,3.0,Vector2(10.0,10.0),small).status=="invalid","legacy lane domain")
	check(L.audit_offset(cal,0.0,Vector2(INF,4.0),small).status=="invalid","nonfinite width veto")
	check(L.audit_offset(cal,0.0,Vector2(4.0,4.0),small,-0.5).status=="invalid","negative reserve")
	check(L.audit_offset(cal,0.0,Vector2(4.0,4.0),{}).status=="invalid","missing body")
	check(L.fit([{"lane_units":1.0,"offset_m":1.0,"tolerance_m":0.001},{"lane_units":2.0,"offset_m":2.0,"tolerance_m":0.001}],1,"same side").is_empty(),"both sides required")
	check(L.fit([{"lane_units":-2.0,"offset_m":-1.0,"tolerance_m":0.001},{"lane_units":2.0,"offset_m":2.0,"tolerance_m":0.001}],1,"incompatible").is_empty(),"incompatible anchors")
	check(L.hypothesis(1.0,0).is_empty(),"invalid polarity")
	var forged: Dictionary=cal.duplicate(true)
	forged.metric_calibrated=true
	check(L.audit_offset(forged,0.0,Vector2(4.0,4.0),small).status=="invalid","forged calibration veto")
	var snapshot: PackedByteArray=var_to_bytes([cal,small])
	check(L.audit_offset(cal,2.0,Vector2(4.0,3.0),small)==a and var_to_bytes([cal,small])==snapshot,"deterministic immutable")
	check(not a.metric_calibrated and not a.sporting_ready and not a.motion_authorized,"static research only")
	var bodies: Dictionary=I.asset_hypotheses()
	check(not bodies.is_empty(),"procedural envelope hypotheses")
	if bodies.is_empty():
		quit(1)
		return
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	check(not directory.is_empty() and manifest.tracks.size()==15,"pinned source coverage")
	var tracks: Dictionary={}
	for track in season.tracks:
		tracks[track.code]=track
	var reports: Array=[]
	var total: int=0
	var vetoes: int=0
	for row in manifest.tracks:
		var code: String=row.code
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),str(manifest.source)+"@"+str(manifest.commit))
		check(not src.is_empty(),"source "+code)
		if src.is_empty():
			continue
		var track: Dictionary=tracks[code]
		var legacy: Dictionary=M.build_centerline(track)
		var fit: Dictionary=M.alignment(legacy.points_m,src.points_m,256)
		var reg: Dictionary=S.from_shape_fit(float(src.length_m),fit.best) if not fit.is_empty() else {}
		var shape: Dictionary=Space.profile(track)
		check(not reg.is_empty() and shape.has("widths"),"registration and legacy profile "+code)
		if reg.is_empty():
			continue
		var valid: bool=true
		var monotone: bool=true
		var cases: int=0
		var counts: Dictionary={}
		for polarity in [-1,1]:
			var cals: Array=[L.hypothesis(0.8,polarity),L.hypothesis(1.0,polarity)]
			for scale_index in range(2):
				for size in ["small","large"]:
					counts["%s/%s/%s"%[polarity,scale_index,size]]=0
			for i in range(256):
				var p: float=float(i)/256.0
				var limit: float=Space.lane_limit(track,p,shape)
				var widths: Vector2=S.oriented_widths(reg,src,p)
				for lane in [-limit,0.0,limit]:
					var results: Array=[]
					for scale_index in range(2):
						for size in ["small","large"]:
							var result: Dictionary=L.audit_offset(cals[scale_index],float(lane),widths,bodies[size])
							cases+=1
							if result.status not in ["static_contained","static_veto"]:
								valid=false
								results.append(false)
								continue
							var center: float=float(lane)*float(polarity)*(0.8 if scale_index==0 else 1.0)
							var spread: float=absf(float(lane))*0.0005
							var expected: float=minf(float(widths.x)-center-spread,float(widths.y)+center-spread)-float(bodies[size].width_m)*0.5-0.5-L.GUARD
							valid=valid and near(result.margin_m,expected) and not result.metric_calibrated and not result.sporting_ready and not result.motion_authorized
							results.append(result.contained)
							if not result.contained:
								counts["%s/%s/%s"%[polarity,scale_index,size]]+=1
					# For a fixed signed offset, larger scale may move AWAY
					# from the limiting opposite edge. Only body-size monotonicity
					# is unconditional; do not impose scale monotonicity.
					monotone=monotone and (not results[1] or results[0]) and (not results[3] or results[2])
		check(valid,"all independent scalar comparisons "+code)
		check(monotone,"larger body cannot improve containment "+code)
		check(cases==6144 and counts.size()==8,"exact campaign coverage "+code)
		var sum: int=0
		for key in counts:
			sum+=int(counts[key])
		total+=cases
		vetoes+=sum
		reports.append({"code":code,"cases":cases,"vetoes":sum,"by_hypothesis":counts,"metric_calibrated":false,"sporting_ready":false})
	check(reports.size()==15 and total==92160 and manifest.missing==["MON","EUR","SIN","KOR","IND"],"full source campaign without invented widths")
	print("METRIC_LATERAL_CALIBRATION_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"tracks":reports,"cases":total,"vetoes":vetoes,"missing":manifest.missing,"metric_calibrated":false,"sporting_ready":false,"motion_authorized":false}))
	if failures.is_empty(): print("METRIC_LATERAL_CALIBRATION_PASS")
	quit(0 if failures.is_empty() else 1)
