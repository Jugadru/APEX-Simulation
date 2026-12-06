extends SceneTree
const A=preload("res://scripts/experimental/race_asset_calibration_039.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
const Model=preload("res://scripts/car_model_3d.gd")
const R=preload("res://scripts/experimental/race_metric_circuit_039.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("ASSET_CALIBRATION_FAIL ",label)
func targets(m: Dictionary,scale: float) -> Dictionary:
	var out: Dictionary={"unit":"laboratory_m","kind":"synthetic_anchor_hypothesis","provenance":"generated consistency fixture, not real vehicle data"}
	for key in A.ANCHORS:
		out[key]={"value_m":float(m[key])*scale,"tolerance_m":0.001}
	return out
func _run() -> void:
	var m: Dictionary=A.measure_neutral()
	check(not m.is_empty(),"fresh neutral model measured")
	if m.is_empty():
		quit(1)
		return
	check(m.mesh_count==98,"all physical mesh instances accounted")
	check(absf(float(m.wheelbase)-2.67)<0.00001 and absf(float(m.front_track)-1.96)<0.00001 and absf(float(m.rear_track)-1.96)<0.00001,"actual mount centres")
	check(not bool(m.metric_calibrated) and not bool(m.sporting_ready),"presentation units retained")
	check(m.half_length>=m.raw.half_length_units and m.half_width>=m.raw.half_width_units,"neutral envelope covered")
	var model: Node3D=Model.new("#ffffff","",1)
	root.add_child(model)
	var samples: int=0
	var max_l: float=0.0
	var max_w: float=0.0
	for steer in [-0.27,-0.13,0.0,0.13,0.27]:
		for pitch in [-0.0225,0.0225]:
			for roll in [-0.0297,0.0297]:
				for drs in [-0.48,-0.24,0.0]:
					for i in range(16):
						for pivot in model.steering_pivots:
							pivot.rotation.y=steer
						for wheel in model.wheel_spins:
							wheel.rotation.x=TAU*float(i)/16.0
						model.chassis.rotation=Vector3(pitch,0.0,roll)
						model.chassis.position.y=0.009
						model.drs_flap.rotation.x=drs
						var actual: Dictionary=F.measure(model)
						max_l=maxf(max_l,float(actual.half_length_units))
						max_w=maxf(max_w,float(actual.half_width_units))
						samples+=1
	check(samples==960 and max_l<=m.half_length and max_w<=m.half_width,"independent animation samples within analytic bounds")
	model.free()
	var t: Dictionary=targets(m,1.0)
	var frozen: PackedByteArray=var_to_bytes([m,t])
	var good: Dictionary=A.fit_hypothesis(m,t)
	check(bool(good.certified) and good.scale_min_m_per_unit<=1.0 and good.scale_max_m_per_unit>=1.0,"consistent uniform scale")
	check(not bool(good.metric_calibrated) and not bool(good.motion_authorized) and not bool(good.sporting_ready),"hypothesis never authorizes sport")
	check(F._valid_body(good.body),"compatible laboratory footprint")
	check(good.body.length_m>=2.0*m.half_length and good.body.width_m>=2.0*m.half_width,"upper envelope")
	check(A.fit_hypothesis(m,t)==good and var_to_bytes([m,t])==frozen,"determinism and immutability")
	var smaller: Dictionary=A.fit_hypothesis(m,targets(m,0.8))
	check(bool(smaller.certified) and smaller.body.length_m<good.body.length_m and smaller.body.width_m<good.body.width_m,"independent scale hypothesis")
	var bad: Dictionary=t.duplicate(true)
	bad.front_track.value_m*=1.25
	check(str(A.fit_hypothesis(m,bad).status)=="incompatible_anchors","inconsistent geometry rejected")
	bad=t.duplicate(true)
	bad.erase("rear_track")
	check(str(A.fit_hypothesis(m,bad).status)=="invalid","missing anchor rejected")
	bad=t.duplicate(true)
	bad.kind="real_vehicle"
	check(str(A.fit_hypothesis(m,bad).status)=="invalid","unverified real calibration rejected")
	bad=t.duplicate(true)
	bad.wheelbase.tolerance_m=0.0
	check(str(A.fit_hypothesis(m,bad).status)=="invalid","zero tolerance rejected")
	bad=t.duplicate(true)
	bad.wheelbase.value_m=INF
	check(str(A.fit_hypothesis(m,bad).status)=="invalid","nonfinite anchor rejected")
	bad=t.duplicate(true)
	bad.unit="presentation_world_unit"
	check(str(A.fit_hypothesis(m,bad).status)=="invalid","wrong target units rejected")
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var rows: Array=[]
	var edges: int=0
	var small_veto: int=0
	var large_veto: int=0
	check(not directory.is_empty() and manifest.tracks.size()==15,"all pinned references required")
	for row in manifest.tracks:
		var ref: Dictionary=R.load_metric_reference(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),str(manifest.source)+"@"+str(manifest.commit)+"/tracks/"+str(row.file))
		check(not ref.is_empty(),"source "+str(row.code))
		if ref.is_empty():
			continue
		var s: Dictionary=R.audit_reference_lap(ref,smaller.body)
		var l: Dictionary=R.audit_reference_lap(ref,good.body)
		check(s.status!="invalid" and l.status!="invalid" and s.count==ref.loop.points_m.size() and l.count==s.count,"full edge accounting "+str(row.code))
		check(s.contained+s.vetoes==s.count and l.contained+l.vetoes==l.count and l.vetoes>=s.vetoes,"monotone vetoes "+str(row.code))
		edges+=int(s.count)
		small_veto+=int(s.vetoes)
		large_veto+=int(l.vetoes)
		rows.append({"code":row.code,"edges":s.count,"small_vetoes":s.vetoes,"large_vetoes":l.vetoes,"small_slack_m":s.minimum_slack_m,"large_slack_m":l.minimum_slack_m})
	check(rows.size()==15 and edges==15906,"complete pinned edge count")
	print("METRIC_ASSET_CALIBRATION_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"measurement":m,"sample_count":samples,"sampled_half_length":max_l,"sampled_half_width":max_w,"scale_one":good,"scale_point_eight":smaller,"tracks":rows,"edges":edges,"small_vetoes":small_veto,"large_vetoes":large_veto,"metric_calibrated":false,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_ASSET_CALIBRATION_PASS")
	quit(0 if failures.is_empty() else 1)
