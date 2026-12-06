extends SceneTree
const R=preload("res://scripts/experimental/race_metric_circuit_039.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("METRIC_CIRCUIT_FAIL ",label)
func flat(v: float) -> Array:
	return [v,v,v,v]
func curve(y: float,ref: String="synthetic square") -> Dictionary:
	return {"x":[0.0,10.0,20.0,30.0],"y":flat(y),"yaw_rad":flat(0.0),"unit":"laboratory_m","source_ref":ref,"provenance":"synthetic timed chord"}
func car(id: String,y: float,body: Dictionary) -> Dictionary:
	return {"id":id,"body":body,"segments":[{"start_ms":0,"end_ms":1000,"curve":curve(y),"source_edge_index":0}],"limits":{"unit":"laboratory_si","provenance":"synthetic","min_speed_mps":1.0,"max_speed_mps":50.0,"max_accel_mps2":30.0,"max_yaw_rate_radps":1.5,"max_yaw_accel_radps2":4.0,"max_slip_rad":0.3}}
func _run() -> void:
	var csv: String="# x_m,y_m,w_tr_right_m,w_tr_left_m\n0,0,10,12\n30,0,10,12\n30,30,10,12\n0,30,10,12\n"
	var ref: Dictionary=R.load_metric_reference(csv,120.0,"synthetic square")
	var small: Dictionary=F.laboratory_body(5.0,2.0,"small synthetic")
	var large: Dictionary=F.laboratory_body(6.5,2.5,"large synthetic")
	check(not ref.is_empty(),"metric reference imported")
	check(ref.width_status=="satellite_estimate_unverified" and not ref.sporting_ready,"source uncertainty retained")
	var a: Dictionary=R.audit_piece(ref,curve(0.0),small,0)
	var b: Dictionary=R.audit_piece(ref,curve(0.0),large,0)
	check(bool(a.certified) and bool(b.certified) and b.minimum_slack_m<a.minimum_slack_m,"unequal body radii")
	check(not bool(R.audit_piece(ref,curve(8.0),large,0).certified),"edge clearance veto")
	check(str(R.audit_piece(ref,curve(0.0,"wrong source"),small,0).status)=="invalid","wrong source rejected")
	check(str(R.audit_piece(ref,curve(0.0),small,4).status)=="invalid","invalid edge rejected")
	var yaw: Dictionary=curve(0.0)
	yaw.yaw_rad=[0.0,3.0,-3.0,0.0]
	check(R.audit_piece(ref,yaw,small,0)==a,"circumcircle covers all orientations")
	var bulge: Dictionary=curve(0.0)
	bulge.y=[0.0,20.0,20.0,0.0]
	check(not bool(R.audit_piece(ref,bulge,small,0).certified),"interior excursion veto")
	check(str(R.audit_piece(ref,curve(0.0),small,0,-0.1).status)=="invalid","negative edge reserve")
	var c1: Dictionary=car("A",-2.0,small)
	var c2: Dictionary=car("B",2.0,large)
	var frozen: PackedByteArray=var_to_bytes([ref,c1,c2])
	var combined: Dictionary=R.audit_roster(ref,[c1,c2],["A","B"],0,1000)
	check(bool(combined.certified) and combined.pieces_completed==2,"source and physical gates composed")
	check(not bool(combined.motion_authorized) and not bool(combined.sporting_ready),"no sporting authorization")
	check(R.audit_roster(ref,[c2,c1],["B","A"],0,1000)==combined,"deterministic order")
	check(var_to_bytes([ref,c1,c2])==frozen,"immutable inputs")
	var shifted: Dictionary=car("B",8.0,large)
	var denied: Dictionary=R.audit_roster(ref,[c1,shifted],["A","B"],0,1000)
	check(not bool(denied.certified) and bool(denied.physical.certified) and denied.veto_id=="B","physical pass cannot override source veto")
	var missing: Dictionary=c2.duplicate(true)
	missing.segments[0].erase("source_edge_index")
	check(str(R.audit_roster(ref,[c1,missing],["A","B"],0,1000).reason)=="source_edge_sequence","missing source assignment veto")
	check(str(R.audit_roster(ref,[c1,car("B",-2.0,large)],["A","B"],0,1000).reason)=="physical_gate","source alone insufficient")
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var reports: Array=[]
	var total_edges: int=0
	var total_small_veto: int=0
	var total_large_veto: int=0
	check(not directory.is_empty() and manifest.tracks.size()==15,"pinned sources required")
	for row in manifest.tracks:
		var source_ref: String=str(manifest.source)+"@"+str(manifest.commit)+"/tracks/"+str(row.file)
		var actual: Dictionary=R.load_metric_reference(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),source_ref)
		check(not actual.is_empty(),"reference import "+str(row.code))
		if actual.is_empty():
			continue
		var s: Dictionary=R.audit_reference_lap(actual,small)
		var l: Dictionary=R.audit_reference_lap(actual,large)
		check(s.status!="invalid" and l.status!="invalid" and s.count==actual.loop.points_m.size() and l.count==s.count,"full source edge coverage "+str(row.code))
		check(s.contained+s.vetoes==s.count and l.contained+l.vetoes==l.count and l.vetoes>=s.vetoes and l.minimum_slack_m<s.minimum_slack_m,"conservative larger body comparison "+str(row.code))
		total_edges+=int(s.count)
		total_small_veto+=int(s.vetoes)
		total_large_veto+=int(l.vetoes)
		reports.append({"code":row.code,"edges":s.count,"small":s,"large":l,"width_status":actual.width_status})
	check(reports.size()==15 and total_edges>0,"all fifteen references accounted")
	print("METRIC_CIRCUIT_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"tracks":reports,"reference_count":reports.size(),"edges":total_edges,"small_vetoes":total_small_veto,"large_vetoes":total_large_veto,"missing":manifest.missing,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_CIRCUIT_PASS")
	quit(0 if failures.is_empty() else 1)
