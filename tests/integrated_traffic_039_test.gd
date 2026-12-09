extends SceneTree
const I=preload("res://scripts/experimental/race_integrated_traffic_039.gd")
const R=preload("res://scripts/experimental/race_metric_circuit_039.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("INTEGRATED_TRAFFIC_FAIL ",label)
func synthetic(width: float) -> Dictionary:
	var csv: String="# x_m,y_m,w_tr_right_m,w_tr_left_m\n"
	for p in [[0,0],[30,0],[60,0],[60,30],[0,30]]:
		csv+="%s,%s,%s,%s\n"%[p[0],p[1],width,width]
	return R.load_metric_reference(csv,180.0,"synthetic corridor")
func expected_corridor(f: Dictionary) -> float:
	# Independent analytic oracle for these straight, synchronized fixtures.
	# No cubic subdivision or production SAT used here.
	var lower: float=INF
	for i in range(f.roster.size()):
		var b: Dictionary=f.roster[i].body
		var radius: float=sqrt(float(b.length_m)*float(b.length_m)+float(b.width_m)*float(b.width_m))*0.5
		lower=minf(lower,float(f.frame.width)-0.5-radius-absf(float(f.offsets[i])))
	return lower
func _run() -> void:
	var bodies: Dictionary=I.asset_hypotheses()
	check(not bodies.is_empty(),"fresh procedural body hypotheses")
	if bodies.is_empty():
		quit(1)
		return
	var wide: Dictionary=synthetic(60.0)
	var narrow: Dictionary=synthetic(4.0)
	check(not wide.is_empty() and not narrow.is_empty(),"synthetic references")
	check(I.run_case(wide,0,bodies,"small_pair").category=="contained","safe pair")
	check(I.run_case(wide,0,bodies,"large_pair").category=="pair_veto","larger same lanes veto")
	check(I.run_case(wide,0,bodies,"mixed_pair").category=="pair_veto","mixed same lanes veto")
	check(I.run_case(wide,0,bodies,"small_triple").category=="contained","safe three cars")
	var intrusion: Dictionary=I.run_case(wide,0,bodies,"third_intrusion")
	check(intrusion.category=="pair_veto" and intrusion.report.physical.clearance.veto_pair==["C01","C02"],"specific third car pair veto")
	check(I.run_case(wide,0,bodies,"outside_corridor").category=="corridor_veto","off-corridor veto despite safe pair")
	check(I.run_case(narrow,0,bodies,"small_pair").category=="corridor_veto","narrow source veto")
	var fixture: Dictionary=I.fixture(wide,0,bodies,"small_pair")
	var frozen: PackedByteArray=var_to_bytes([wide,fixture,bodies])
	var good: Dictionary=R.audit_roster(wide,fixture.roster,fixture.ids,0,1000)
	check(bool(good.certified) and good.physical.clearance.pairs_completed==1 and good.physical.cars_completed==2 and good.pieces_completed==2,"all three gates accounted")
	check(R.audit_roster(wide,[fixture.roster[1],fixture.roster[0]],["C01","C00"],0,1000)==good,"order invariant")
	check(var_to_bytes([wide,fixture,bodies])==frozen,"inputs immutable")
	check(not bool(good.motion_authorized) and not bool(good.sporting_ready),"sporting flags closed")
	var altered: Dictionary=fixture.duplicate(true)
	altered.roster[1].limits.max_speed_mps=10.0
	check(I.classify(R.audit_roster(wide,altered.roster,altered.ids,0,1000))=="kinematic_veto","kinematic limit veto after clearance")
	check(I.classify(R.audit_roster(wide,fixture.roster,["C00"],0,1000))=="unresolved","missing roster IDs fail closed")
	var roster: Array=[]
	var ids: Array=[]
	for i in range(24):
		var id: String="G%02d"%i
		ids.append(id)
		roster.append(I.chord_car(wide,0,id,bodies.small,(float(i)-11.5)*3.5))
	var grid: Dictionary=R.audit_roster(wide,roster,ids,0,1000)
	check(bool(grid.certified) and grid.physical.clearance.pairs_completed==276 and grid.physical.cars_completed==24 and grid.pieces_completed==24,"all 276 pairs in synthetic 24-car roster")
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	check(not directory.is_empty() and manifest.tracks.size()==15,"all pinned sources required")
	var rows: Array=[]
	var totals: Dictionary={"contained":0,"pair_veto":0,"corridor_veto":0,"kinematic_veto":0,"unresolved":0}
	for row in manifest.tracks:
		var ref: Dictionary=R.load_metric_reference(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),str(manifest.source)+"@"+str(manifest.commit)+"/tracks/"+str(row.file))
		check(not ref.is_empty(),"source "+str(row.code))
		if ref.is_empty():
			continue
		var indices: Array=I.sample_indices(ref.loop.points_m.size())
		check(indices.size()==16,"fixed source sample count "+str(row.code))
		var counts: Dictionary={"contained":0,"pair_veto":0,"corridor_veto":0,"kinematic_veto":0,"unresolved":0}
		var by_case: Dictionary={}
		for kind in I.CASES:
			by_case[kind]={"contained":0,"pair_veto":0,"corridor_veto":0,"kinematic_veto":0,"unresolved":0}
		var matches: bool=true
		for index in indices:
			for kind in I.CASES:
				var f: Dictionary=I.fixture(ref,index,bodies,kind)
				var result: Dictionary=I.run_case(ref,index,bodies,kind)
				var category: String=result.category
				counts[category]+=1
				by_case[kind][category]+=1
				totals[category]+=1
				if kind in ["large_pair","mixed_pair","third_intrusion"]:
					matches=matches and category=="pair_veto"
				elif kind=="outside_corridor":
					matches=matches and category=="corridor_veto"
				else:
					var slack: float=expected_corridor(f)
					if absf(slack)>0.001:
						matches=matches and category==("contained" if slack>0.0 else "corridor_veto")
					else:
						matches=matches and category in ["contained","corridor_veto"]
				if category=="contained":
					matches=matches and result.report.pieces_completed==f.roster.size() and result.report.physical.cars_completed==f.roster.size() and float(result.report.minimum_slack_m)>0.0
		check(matches and counts.unresolved==0 and counts.kinematic_veto==0,"independent oracle and exact negative controls "+str(row.code))
		check(counts.contained+counts.pair_veto+counts.corridor_veto==96,"all cases accounted "+str(row.code))
		rows.append({"code":row.code,"indices":indices,"counts":counts,"by_case":by_case})
	check(rows.size()==15 and totals.contained+totals.pair_veto+totals.corridor_veto==1440,"full fixed campaign")
	print("METRIC_INTEGRATED_TRAFFIC_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"tracks":rows,"totals":totals,"scenarios":1440,"grid_pairs":grid.physical.clearance.pairs_completed,"metric_calibrated":false,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_INTEGRATED_TRAFFIC_PASS")
	quit(0 if failures.is_empty() else 1)
