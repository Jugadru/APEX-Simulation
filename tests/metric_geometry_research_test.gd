extends SceneTree
const M = preload("res://scripts/experimental/race_metric_geometry.gd")
const Opportunity = preload("res://scripts/experimental/race_opportunity_observer.gd")
const Adaptive = preload("res://scripts/experimental/race_adaptive_lines_032.gd")
const Judgement = preload("res://scripts/experimental/race_driver_judgement_033.gd")
const ManeuverChoice = preload("res://scripts/experimental/race_maneuver_choice_034.gd")
const Defense035 = preload("res://scripts/experimental/race_defensive_intelligence_035.gd")
const Abort036 = preload("res://scripts/experimental/race_safe_abort_036.gd")
const Multi037 = preload("res://scripts/experimental/race_multi_car_battles_037.gd")
const Gate039 = preload("res://scripts/experimental/race_sporting_gate_039.gd")
const Footprint039 = preload("res://scripts/experimental/race_footprint_contract_039.gd")
const PhysicalWake = preload("res://scripts/experimental/race_physical_wake_031.gd")
const WakePower = preload("res://scripts/core/race_powertrain_070.gd")
const WakeTyre = preload("res://scripts/core/race_tyre_grip_071.gd")
const WakeLong = preload("res://scripts/core/race_longitudinal_069.gd")
const WakeReplay = preload("res://scripts/core/race_replay_0660.gd")
const WakeVehicle = preload("res://scripts/core/race_vehicle_dynamics_072.gd")
const RaceEngine = preload("res://scripts/race_engine.gd")
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("METRIC_GEOMETRY_FAIL ",label)

func sweep(s0: float, s1: float, d0: float, d1: float) -> Dictionary:
	return {"s0":s0,"s1":s1,"d0":d0,"d1":d1,"length":5.0,"width":2.0}
func corridor_fixture() -> void:
	# A synthetic 12m -> 8m narrowing with 10m asymmetric section; no
	# assertion that these widths occur at these locations on real Suzuka.
	var p: Dictionary=M.width_profile(1000.0,[{"s":0.0,"left":6.0,"right":6.0},{"s":100.0,"left":6.0,"right":6.0},{"s":120.0,"left":4.0,"right":4.0},{"s":200.0,"left":4.0,"right":4.0},{"s":300.0,"left":6.0,"right":4.0},{"s":900.0,"left":6.0,"right":6.0}],"synthetic laboratory")
	check(not p.is_empty(),"variable width profile valid")
	if p.is_empty(): return
	check(M.edges_at(p,110.0).is_equal_approx(Vector2(5.0,5.0)),"interpolated narrowing")
	check(M.edges_at(p,300.0).is_equal_approx(Vector2(6.0,4.0)),"asymmetric local width")
	check(M.edges_at(p,1000.0).is_equal_approx(M.edges_at(p,0.0)),"periodic width seam")
	check(M.width_profile(1000.0,[{"s":0.0,"left":6.0,"right":6.0},{"s":0.0,"left":4.0,"right":4.0}],"synthetic").is_empty(),"duplicate knot rejected")
	var four: Array=[]
	for lane in [-3.9,-1.3,1.3,3.9]: four.append(sweep(50.0,62.0,lane,lane))
	var frozen: PackedByteArray=var_to_bytes([p,four])
	var wide: Dictionary=M.validate_frame(p,four,0.5,0.5,0.5)
	check(bool(wide.safe),"four moving parallel cars on 12m laboratory section")
	check(var_to_bytes([p,four])==frozen,"frame validation does not mutate input")
	var narrow: Array=[]
	for lane in [-3.9,-1.3,1.3,3.9]: narrow.append(sweep(110.0,125.0,lane,lane))
	var pinch: Dictionary=M.validate_frame(p,narrow,0.5,0.5,0.5)
	check(not bool(pinch.safe) and pinch.edges==[0,3] and pinch.pairs.is_empty(),"narrowing vetoes outer footprints without invented merge")
	var three: Array=[sweep(50.0,62.0,-2.6,-2.6),sweep(50.0,62.0,0.0,0.0),sweep(50.0,62.0,2.6,2.6)]
	check(bool(M.validate_frame(p,three,0.5,0.5,0.5).safe),"three legal parallel corridors")
	var crossing: Array=[sweep(50.0,62.0,-2.6,2.6),sweep(50.0,62.0,0.0,0.0),sweep(50.0,62.0,2.6,-2.6)]
	var conflict: Dictionary=M.validate_frame(p,crossing,0.5,0.5,0.5)
	check(not bool(conflict.safe) and conflict.pairs.size()==3,"continuous sweep rejects all crossing pairs including nonadjacent")
	check(not M.swept_conflict(sweep(30.0,42.0,-2.6,2.6),sweep(50.0,62.0,2.6,-2.6),1000.0,0.5,0.5),"lateral crossover behind clear rival")
	check(M.swept_conflict(sweep(995.0,1007.0,0.0,0.0),sweep(1.0,5.0,0.0,0.0),1000.0,0.5,0.5),"collision through finish-line wrap")
	check(not M.swept_conflict(sweep(995.0,1007.0,-1.3,-1.3),sweep(1.0,5.0,1.3,1.3),1000.0,0.5,0.5),"separate corridors through finish-line wrap")
	check(M.swept_edges_clear(p,995.0,1007.0,3.9,3.9,5.0,2.0,0.5),"width footprint crosses finish seam")
	check(not M.swept_edges_clear(p,118.0,119.0,2.6,2.6,5.0,2.0,0.5),"front bumper enters narrow section before centre")
	check(M.swept_conflict(sweep(50.0,49.0,0.0,0.0),sweep(80.0,81.0,0.0,0.0),1000.0,0.5,0.5),"invalid reverse proposal fails closed")
	print("METRIC_CORRIDOR_REPORT ",JSON.stringify({"quality":"synthetic laboratory","four_parallel":wide,"narrowing":pinch,"three_crossing":conflict}))


func trajectory_fixture() -> void:
	var start: Dictionary=M.smooth_offset(0.0,80.0,-3.0,3.0)
	var finish: Dictionary=M.smooth_offset(80.0,80.0,-3.0,3.0)
	check(float(start.d)==-3.0 and float(finish.d)==3.0 and float(start.slope)==0.0 and float(finish.slope)==0.0 and float(start.second)==0.0 and float(finish.second)==0.0,"smooth offset joins without first or second derivative jump")
	check(is_equal_approx(M.trajectory_curvature(0.01,0.0,2.0,0.0,0.0),M.constant_offset_curvature(0.01,2.0)),"variable formula reduces to constant-offset curvature")
	check(is_equal_approx(M.trajectory_curvature(0.0,0.0,0.0,0.2,0.01),0.01/pow(1.04,1.5)),"straight lane change curvature includes lateral second derivative")
	check(is_inf(M.trajectory_curvature(0.5,0.0,2.0,0.0,0.0)),"singular trajectory rejected")
	var centre: Dictionary=M.trajectory_segment(120.0,0.01,0.0,0.0,120)
	var inside: Dictionary=M.trajectory_segment(120.0,0.01,2.0,2.0,120)
	var outside: Dictionary=M.trajectory_segment(120.0,0.01,-2.0,-2.0,120)
	var crossover: Dictionary=M.trajectory_segment(120.0,0.01,-3.0,3.0,120)
	var mirror: Dictionary=M.trajectory_segment(120.0,-0.01,3.0,-3.0,120)
	var straight: Dictionary=M.trajectory_segment(120.0,0.0,-3.0,3.0,120)
	check(not centre.is_empty() and not inside.is_empty() and not outside.is_empty() and not crossover.is_empty() and not mirror.is_empty() and not straight.is_empty(),"all laboratory candidates construct")
	if centre.is_empty() or inside.is_empty() or outside.is_empty() or crossover.is_empty() or mirror.is_empty() or straight.is_empty(): return
	check(absf(float(centre.length_m)-120.0)<0.000001 and absf(float(inside.length_m)-117.6)<0.000001 and absf(float(outside.length_m)-122.4)<0.000001,"analytic constant-offset distances")
	check(float(straight.length_m)>120.0,"smooth lane change adds physical distance on straight")
	check(absf(float(crossover.length_m)-float(mirror.length_m))<0.000001,"left-right mirrored path distance")
	check(is_equal_approx(float(crossover.nodes[30].curvature),-float(mirror.nodes[30].curvature)),"left-right mirrored signed curvature")
	var refined: Dictionary=M.trajectory_segment(120.0,0.01,-3.0,3.0,240)
	check(absf(float(refined.length_m)-float(crossover.length_m))<0.0001,"distance integration convergence at doubled resolution")
	var times: Dictionary={}
	for item in [["centre",centre],["inside",inside],["outside",outside],["crossover",crossover],["mirror",mirror]]:
		var path: Dictionary=item[1]
		var envelope: Dictionary=M.traversal(path,30.0,30.0,85.0,20.0,5.0,12.0)
		check(not envelope.is_empty(),"feasible equal entry-exit laboratory speed envelope "+str(item[0]))
		if envelope.is_empty(): continue
		var speeds: PackedFloat64Array=envelope.speed_mps
		var dist: PackedFloat64Array=path.distance_m
		var caps: PackedFloat64Array=envelope.caps_mps
		var bounded: bool=true
		for i in range(1,speeds.size()):
			var ds: float=dist[i]-dist[i-1]
			var ax: float=(speeds[i]*speeds[i]-speeds[i-1]*speeds[i-1])/(2.0*ds)
			bounded=bounded and ax<=5.000001 and ax>=-12.000001 and speeds[i]<=caps[i]+0.000001
		check(bounded and is_equal_approx(speeds[0],30.0) and is_equal_approx(speeds[-1],30.0),"envelope obeys sampled caps and longitudinal bounds "+str(item[0]))
		times[str(item[0])]=envelope.time_s
	var dry: Dictionary=M.traversal(crossover,25.0,25.0,85.0,20.0,5.0,12.0)
	var wet: Dictionary=M.traversal(crossover,25.0,25.0,85.0,12.0,3.0,7.0)
	check(not dry.is_empty() and not wet.is_empty() and float(wet.time_s)>float(dry.time_s),"reduced laboratory grip increases traversal time")
	check(M.traversal(inside,80.0,30.0,85.0,20.0,5.0,12.0).is_empty(),"impossible high entry rejected rather than teleported")
	check(M.traversal(centre,0.0,40.0,85.0,20.0,0.1,12.0).is_empty(),"unreachable requested exit speed rejected")
	check(M.traversal(centre,40.0,0.0,85.0,20.0,5.0,0.1).is_empty(),"unreachable braking target rejected")
	check(times.has("crossover") and times.has("mirror") and is_equal_approx(float(times.get("crossover",0.0)),float(times.get("mirror",-1.0))),"mirrored traversal time")
	print("METRIC_TRAJECTORY_REPORT ",JSON.stringify({"quality":"constant-curvature synthetic laboratory","distance_m":{"centre":centre.length_m,"inside":inside.length_m,"outside":outside.length_m,"crossover":crossover.length_m,"straight_crossover":straight.length_m},"time_s":times,"dry_s":dry.get("time_s",-1.0),"reduced_grip_s":wet.get("time_s",-1.0)}))


func calendar_fixture(tracks: Array) -> void:
	var expected: Array=["AUS","MAL","CHN","BHR","ESP","MON","CAN","EUR","GBR","GER","HUN","BEL","ITA","SIN","JPN","KOR","IND","UAE","USA","BRA"]
	var frozen: PackedByteArray=var_to_bytes(tracks)
	var profiles: Dictionary=M.calendar_profiles(tracks)
	check(profiles.keys()==expected,"all 20 season circuits in original calendar order")
	check(var_to_bytes(tracks)==frozen,"calendar input unchanged")
	var reports: Array=[]
	var provisional: Array=[]
	var referenced: int=0
	for track in tracks:
		var code: String=str(track.code)
		check(profiles.has(code),"metric profile "+code)
		if not profiles.has(code): continue
		var p: Dictionary=profiles[code]
		var pts: Array=p.points_m
		var distances: PackedFloat64Array=p.distances_m
		var measured: float=0.0
		var minimum: float=INF
		var monotonic: bool=distances.size()==pts.size() and distances[0]==0.0
		for i in range(pts.size()):
			var segment: float=pts[i].distance_to(pts[(i+1)%pts.size()])
			measured+=segment
			minimum=minf(minimum,segment)
			if i>0: monotonic=monotonic and distances[i]>distances[i-1]
		var declared: float=float(track.lap_km)*1000.0
		check(absf(float(p.length_m)-declared)<0.001 and absf(measured-declared)<0.02,"metric lap closure "+code)
		check(monotonic and minimum>0.0 and distances[-1]<float(p.length_m),"positive periodic arc lengths "+code)
		check(str(p.source_quality)==str(track.geometry_quality) and str(p.source)==str(track.geometry_source),"source provenance preserved "+code)
		check(str(p.width_status)=="unknown" and not p.has("width_m") and not bool(p.historical_layout_verified) and not bool(p.sporting_ready),"unknown local geometry cannot activate "+code)
		if str(p.source_quality)=="schematic_not_historical": provisional.append(code)
		elif str(p.source_quality)=="licensed_geojson_reference": referenced+=1
		reports.append({"code":code,"declared_m":declared,"measured_m":measured,"scale":p.scale,"minimum_segment_m":minimum,"source_quality":p.source_quality,"width_status":p.width_status,"sporting_ready":p.sporting_ready})
	check(provisional==["EUR","KOR","IND"] and referenced==17,"source inventory identifies three placeholders and 17 references")
	if not tracks.is_empty(): check(M.calendar_profiles([tracks[0],tracks[0]]).is_empty(),"duplicate circuit code rejected")
	check(M.calendar_profiles([{"code":"INVALID","lap_km":5.0,"points":[]}]).is_empty(),"invalid centreline rejected")
	print("METRIC_CALENDAR_REPORT ",JSON.stringify({"count":profiles.size(),"reference_count":referenced,"provisional":provisional,"tracks":reports,"historical_layout_certified":false,"local_widths_certified":false}))



func alignment_fixture() -> void:
	# Asymmetric closed polygon, exact 200m perimeter. Transform, shift,
	# reverse and reflect independently; no real circuit is certified.
	var original: Array=[Vector2(0,0),Vector2(60,0),Vector2(60,20),Vector2(20,20),Vector2(20,40),Vector2(0,40)]
	var transformed: Array=[]
	for i in range(original.size()):
		var p: Vector2=original[posmod(1-i,original.size())]
		p.y=-p.y
		transformed.append(p.rotated(0.71)*2.5+Vector2(300,-100))
	var frozen: PackedByteArray=var_to_bytes([original,transformed])
	var fit: Dictionary=M.alignment(original,transformed,100)
	check(not fit.is_empty(),"shape registration constructed")
	if fit.is_empty(): return
	check(float(fit.best.normalized_rms)<0.00001,"exact synthetic similarity registered")
	check(bool(fit.best.reversed) and bool(fit.best.reflected),"reverse and coordinate reflection distinguished")
	check(absf(float(fit.best.source_start_fraction)-0.3)<0.000001,"cyclic start offset recovered")
	check(fit.alternatives.size()==4 and not bool(fit.sporting_ready) and not bool(fit.direction_verified),"four arms reported without certification")
	check(var_to_bytes([original,transformed])==frozen,"registration immutable")
	var wrong: Array=original.duplicate()
	wrong[3]=Vector2(42,10)
	var mismatch: Dictionary=M.alignment(original,wrong,100)
	check(not mismatch.is_empty() and float(mismatch.best.normalized_rms)>0.01,"local shape mismatch retained")
	check(M.alignment(original,[Vector2.ZERO],100).is_empty(),"invalid source rejected")
	var src: Dictionary=M.import_metric_csv("# x_m,y_m,w_tr_right_m,w_tr_left_m\n0,0,4,6\n100,0,5,7\n100,100,4,6\n0,100,3,5\n",400.0,"synthetic alignment")
	check(M.aligned_edges(src,{"source_start_fraction":0.25,"reversed":false},0.0).is_equal_approx(Vector2(7,5)),"aligned asymmetric edges preserve source station")
	check(M.aligned_edges(src,{"source_start_fraction":0.25,"reversed":true},0.0).is_equal_approx(Vector2(5,7)),"reversed direction swaps source edges")
	check(M.aligned_edges(src,{"source_start_fraction":0.25,"reversed":true},0.25).is_equal_approx(Vector2(4,6)),"reversed alignment maps progress")


func identity_fixture() -> void:
	var raw: String=JSON.stringify({"type":"FeatureCollection","features":[{"properties":{"id":"lab","Location":"Lab","Name":"Test"},"geometry":{"type":"LineString","coordinates":[[0.0,0.0],[0.001,0.0],[0.001,0.001],[0.0,0.001],[0.0,0.0]]}}]})
	var p: Dictionary=M.import_geojson_reference(raw,"lab","Lab",445.0,"synthetic")
	check(not p.is_empty(),"identified geographic loop imported")
	if not p.is_empty(): check(absf(float(p.length_m)-444.78)<0.1 and not bool(p.sporting_ready),"projection preserves metric distance without sporting activation")
	check(M.import_geojson_reference(raw,"wrong","Lab",445.0,"synthetic").is_empty(),"wrong circuit identity rejected")
	check(M.import_geojson_reference(raw,"lab","Wrong city",445.0,"synthetic").is_empty(),"wrong location rejected")

func brazil_identity_fixture(directory: String, manifest: Dictionary, references: Dictionary) -> void:
	var audit: Dictionary=manifest.geojson_identity_audit
	var geo: Dictionary={}
	for row in audit.references:
		var path: String=directory.path_join(str(row.file))
		check(FileAccess.file_exists(path),"pinned geographical source "+str(row.id))
		if not FileAccess.file_exists(path): continue
		var raw: String=FileAccess.get_file_as_string(path)
		var p: Dictionary=M.import_geojson_reference(raw,str(row.id),str(row.location),float(row.declared_m),str(audit.source)+"@"+str(audit.commit))
		check(not p.is_empty(),"geographic identity verified "+str(row.id))
		if not p.is_empty(): geo[str(row.id)]=p
	if not geo.has("br-1940") or not geo.has("br-1977"): return
	var source: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join("SaoPaulo.csv")),4309.0,"pinned TUM reference")
	check(not source.is_empty(),"Interlagos independent metric reference")
	if source.is_empty(): return
	var correct: Dictionary=M.alignment(geo["br-1940"].points_m,source.points_m)
	var wrong: Dictionary=M.alignment(geo["br-1977"].points_m,source.points_m)
	var legacy: Dictionary=M.alignment(references["BRA"].points_m,source.points_m)
	var legacy_wrong: Dictionary=M.alignment(references["BRA"].points_m,geo["br-1977"].points_m)
	check(not correct.is_empty() and not wrong.is_empty() and not legacy.is_empty() and not legacy_wrong.is_empty(),"four Brazil identity comparisons")
	if correct.is_empty() or wrong.is_empty() or legacy.is_empty() or legacy_wrong.is_empty(): return
	# New research fixture thresholds, not modified sporting requirements.
	check(float(correct.best.normalized_rms)<0.03,"correct independent Interlagos shapes agree")
	check(float(wrong.best.normalized_rms)>0.3,"Jacarepagua is distinct from Interlagos")
	check(float(legacy.best.normalized_rms)>0.3 and float(legacy_wrong.best.normalized_rms)<0.2,"legacy Brazil shape matches wrong circuit, not Interlagos")
	check(str(references["BRA"].source_id)=="br-1977" and not bool(geo["br-1940"].sporting_ready),"legacy untouched, corrected research reference not promoted")
	print("METRIC_BRA_IDENTITY_REPORT ",JSON.stringify({"legacy_id":references["BRA"].source_id,"correct_id":geo["br-1940"].source_id,"correct_name":geo["br-1940"].name,"correct_length_m":geo["br-1940"].length_m,"correct_rms":correct.best.normalized_rms,"wrong_rms":wrong.best.normalized_rms,"legacy_rms":legacy.best.normalized_rms,"legacy_to_wrong_rms":legacy_wrong.best.normalized_rms,"sporting_ready":false}))


# Audit the complete original calendar without promoting historical layouts.
func historical_calendar_fixture(directory: String, manifest: Dictionary, season: Dictionary) -> void:
	var audit: Dictionary=manifest.geojson_identity_audit
	var rows: Array=audit.calendar
	var reports: Array=[]
	var missing: Array=[]
	var mismatches: Array=[]
	var matches: int=0
	var corrected: int=0
	var seen: Dictionary={}
	check(rows.size()==20 and rows.size()==season.tracks.size(),"historical audit covers original calendar")
	for i in range(rows.size()):
		var row: Dictionary=rows[i]
		if i>=season.tracks.size(): break
		var track: Dictionary=season.tracks[i]
		var code: String=str(row.code)
		check(code==str(track.code) and not seen.has(code),"calendar audit order/identity "+code)
		seen[code]=true
		check(float(row.declared_m)==float(track.lap_km)*1000.0 and row.legacy_id==track.get("geometry_source_id",null),"legacy metadata unchanged "+code)
		check(not bool(row.sporting_ready) and not bool(row.historical_layout_verified),"unverified source cannot become sporting geometry "+code)
		if not row.has("id"):
			missing.append(code)
			check(str(row.status)=="missing_reference" and row.legacy_id==null,"explicit source gap "+code)
			continue
		var path: String=directory.path_join(str(row.file))
		check(FileAccess.file_exists(path),"historical reference available "+code)
		if not FileAccess.file_exists(path): continue
		var raw: String=FileAccess.get_file_as_string(path)
		var parsed: Dictionary=JSON.parse_string(raw)
		var props: Dictionary=parsed.features[0].properties
		check(str(props.id)==str(row.id) and str(props.Location)==str(row.location) and str(props.Name)==str(row.name),"pinned circuit identity "+code)
		check(float(props.length)==float(row.metadata_length_m),"pinned length metadata "+code)
		var p: Dictionary=M.import_geojson_reference(raw,str(row.id),str(row.location),float(row.declared_m),str(audit.source)+"@"+str(audit.commit))
		check(not p.is_empty(),"geographic reference projected "+code)
		if p.is_empty(): continue
		check(not bool(p.sporting_ready) and str(p.width_status)=="unknown","no fabricated width or promotion "+code)
		var delta: float=float(row.metadata_length_m)-float(row.declared_m)
		if delta==0.0: matches+=1
		else: mismatches.append(code)
		if row.id!=row.legacy_id:
			corrected+=1
			check(code=="BRA" and str(row.id)=="br-1940" and str(row.status)=="identity_corrected_research_only","only explicit Brazil correction")
		elif delta!=0.0:
			check(str(row.status)=="length_metadata_mismatch","metadata mismatch retained "+code)
		else:
			check(str(row.status)=="metadata_length_matches_unverified_layout","length match remains unverified "+code)
		reports.append({"code":code,"id":row.id,"metadata_length_m":row.metadata_length_m,"declared_m":row.declared_m,"projected_m":p.length_m,"status":row.status,"sporting_ready":false})
	check(reports.size()==17 and matches==12 and mismatches==["AUS","MON","SIN","UAE","USA"] and missing==["EUR","KOR","IND"] and corrected==1,"complete historical identity inventory")
	print("METRIC_HISTORICAL_CALENDAR_REPORT ",JSON.stringify({"total":rows.size(),"imported":reports.size(),"metadata_matches":matches,"mismatches":mismatches,"missing":missing,"corrected_identity_count":corrected,"tracks":reports,"historical_layout_certified":false}))


func historical_outline_fixture(directory: String, manifest: Dictionary, references: Dictionary) -> void:
	var source: Dictionary=manifest.historical_outline_reference
	var path: String=directory.path_join("historical_outlines.json")
	check(FileAccess.file_exists(path),"historical SVG extraction available")
	if not FileAccess.file_exists(path): return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(parsed is Array and parsed.size()==20,"all historical SVG outlines available")
	if not parsed is Array or parsed.size()!=20: return
	var reports: Array=[]
	for i in range(parsed.size()):
		var row: Dictionary=parsed[i]
		var expected: Dictionary=source.tracks[i]
		var code: String=str(row.code)
		check(code==str(expected.code) and row.layout==expected.layout and float(row.declared_m)==float(expected.declared_m),"year-specific circuit layout "+code)
		check(row.commit==source.commit and row.quality==source.quality and row.license==source.license,"outline provenance "+code)
		check(str(row.width_status)=="unknown" and not row.has("width_m") and not bool(row.sporting_ready) and not bool(row.historical_layout_verified) and not bool(row.direction_verified) and not bool(row.timing_line_verified),"no uncertified geometry activation "+code)
		var points: Array[Vector2]=[]
		for pair in row.points_m:
			points.append(Vector2(float(pair[0]),float(pair[1])))
		check(points.size()==1024,"resampled historical outline "+code)
		var measured: float=0.0
		var minimum: float=INF
		for j in range(points.size()):
			var segment: float=points[j].distance_to(points[(j+1)%points.size()])
			measured+=segment
			minimum=minf(minimum,segment)
		check(minimum>0.0 and is_finite(measured) and absf(measured-float(row.declared_m))<0.02,"historical outline metric closure "+code)
		var fit: Dictionary=M.alignment(references[code].points_m,points)
		check(not fit.is_empty(),"legacy versus historical SVG comparison "+code)
		if not fit.is_empty():
			reports.append({"code":code,"layout":row.layout,"length_m":measured,"legacy_shape_rms":fit.best.normalized_rms,"quality":row.quality,"sporting_ready":false})
	check(reports.size()==20,"full historical outline comparison")
	print("METRIC_HISTORICAL_OUTLINE_REPORT ",JSON.stringify({"count":reports.size(),"tracks":reports,"survey_certified":false,"widths_certified":false}))


func capacity_fraction_fixture() -> void:
	var profile: Dictionary=M.width_profile(100.0,[{"s":0.0,"left":4.0,"right":4.0},{"s":50.0,"left":6.0,"right":6.0}],"synthetic triangular width")
	check(is_equal_approx(M.static_capacity_fraction(profile,3,2.0,0.5,0.5),1.0),"three-car static threshold over whole synthetic lap")
	check(is_equal_approx(M.static_capacity_fraction(profile,4,2.0,0.5,0.5),0.375),"four-car static fraction integrates both slopes and seam")
	check(is_zero_approx(M.static_capacity_fraction(profile,5,2.0,0.5,0.5)),"five-car static threshold absent")
	check(M.static_capacity_fraction(profile,0,2.0,0.5,0.5)==-1.0,"invalid capacity argument rejected")
	var frozen: PackedByteArray=var_to_bytes(profile)
	M.static_capacity_fraction(profile,4,2.0,0.5,0.5)
	check(var_to_bytes(profile)==frozen,"capacity calculation immutable")

# Compare genuinely distinct reference sources, not just rescaled legacy.
# No alignment transfers width into the historical outline automatically.
func cross_source_fixture(directory: String, manifest: Dictionary) -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("historical_outlines.json")))
	if not raw is Array or raw.size()!=20:
		check(false,"historical reference data available for cross-source audit")
		return
	var outlines: Dictionary={}
	for row in raw:
		var points: Array[Vector2]=[]
		for pair in row.points_m: points.append(Vector2(float(pair[0]),float(pair[1])))
		outlines[str(row.code)]=points
	var reports: Array=[]
	var geo_by_code: Dictionary={}
	for row in manifest.geojson_identity_audit.calendar:
		if row.has("id"): geo_by_code[str(row.code)]=row
	for row in manifest.tracks:
		var code: String=str(row.code)
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned independent TUM metric reference")
		check(not src.is_empty() and outlines.has(code),"metric and historical references available "+code)
		if src.is_empty() or not outlines.has(code): continue
		var historical: Dictionary=M.alignment(outlines[code],src.points_m,128)
		check(not historical.is_empty(),"historical SVG to metric alignment "+code)
		if historical.is_empty(): continue
		var refined: Dictionary=M.alignment(outlines[code],src.points_m,256)
		check(not refined.is_empty(),"refined historical SVG to metric alignment "+code)
		if refined.is_empty(): continue
		var capacity: Array=[]
		var last: float=1.0
		for n in range(2,7):
			var fraction: float=M.static_capacity_fraction(src.edges,n,2.0,0.5,0.5)
			check(is_finite(fraction) and fraction>=0.0 and fraction<=last+0.000001,"nested static width fractions "+code+" "+str(n))
			capacity.append(fraction)
			last=fraction
		reports.append({"code":code,"historical_to_metric_rms_128":historical.best.normalized_rms,"historical_to_metric_rms_256":refined.best.normalized_rms,"source_start_fraction_256":refined.best.source_start_fraction,"source_reversed_256":refined.best.reversed,"source_reflected_256":refined.best.reflected,"static_capacity_fraction_2_to_6":capacity,"width_source":"TUM satellite estimates; not mapped onto historical SVG","sporting_ready":false})
	var geo_reports: Array=[]
	for code in geo_by_code:
		var row: Dictionary=geo_by_code[code]
		var src: Dictionary=M.import_geojson_reference(FileAccess.get_file_as_string(directory.path_join(str(row.file))),str(row.id),str(row.location),float(row.declared_m),"pinned geographic reference")
		check(not src.is_empty() and outlines.has(code),"geographic and historical references available "+code)
		if src.is_empty() or not outlines.has(code): continue
		var fit: Dictionary=M.alignment(outlines[code],src.points_m,128)
		check(not fit.is_empty(),"historical SVG to geographic alignment "+code)
		if not fit.is_empty(): geo_reports.append({"code":code,"historical_to_geographic_rms":fit.best.normalized_rms,"geographic_id":row.id})
	check(reports.size()==15 and geo_reports.size()==17,"complete independent cross-source inventory")
	print("METRIC_CROSS_SOURCE_REPORT ",JSON.stringify({"metric_count":reports.size(),"geo_count":geo_reports.size(),"metric":reports,"geographic":geo_reports,"car_width_m":2.0,"edge_m":0.5,"gap_m":0.5,"historical_width_transfer":false,"sporting_ready":false}))


func station_fixture() -> void:
	var circle: Array[Vector2]=[]
	var mirror: Array[Vector2]=[]
	for i in range(720):
		var angle: float=TAU*float(i)/720.0
		circle.append(Vector2(cos(angle),sin(angle))*100.0)
		mirror.append(Vector2(cos(angle),-sin(angle))*100.0)
	var loop: Dictionary=M.station_loop(circle)
	var mirrored: Dictionary=M.station_loop(mirror)
	check(not loop.is_empty() and not mirrored.is_empty(),"periodic circle station index")
	if loop.is_empty() or mirrored.is_empty(): return
	var lap: float=float(loop.length_m)
	check(absf(lap-TAU*100.0)<0.01,"circle polygon length")
	check(M.station_point(loop,0.0).distance_to(M.station_point(loop,lap))<0.00001,"station seam")
	check(M.station_point(loop,-7.0).distance_to(M.station_point(loop,lap-7.0))<0.00001,"negative station wraps")
	var frame: Dictionary=M.station_frame(loop,0.0,10.0)
	var other: Dictionary=M.station_frame(mirrored,0.0,10.0)
	check(not frame.is_empty() and not other.is_empty(),"circle frames valid")
	if frame.is_empty() or other.is_empty(): return
	# This is a polygon, not an analytic circle: a 10m station falls
	# between vertices. Independent regular-polygon interpolation gives
	# the expected circumcircle curvature for those three points.
	var theta: float=TAU/720.0
	var chord: float=200.0*sin(theta*0.5)
	var station_index: float=10.0/chord
	var j: int=floori(station_index)
	var fraction: float=station_index-float(j)
	var x: float=100.0*lerpf(cos(float(j)*theta),cos(float(j+1)*theta),fraction)
	var y: float=100.0*lerpf(sin(float(j)*theta),sin(float(j+1)*theta),fraction)
	var expected: float=2.0*(100.0-x)/(pow(100.0-x,2.0)+y*y)
	check(absf(float(frame.curvature)-expected)<0.00001 and absf(float(other.curvature)+expected)<0.00001,"signed curvature mirror on interpolated polygon")
	check(absf(float(frame.curvature)+float(other.curvature))<0.0000001,"strict reflected curvature cancellation")
	# Retain the original analytic 1/R tolerance at exact circle vertices.
	var stations: PackedFloat64Array=loop.stations_m
	var vertex_frame: Dictionary=M.station_frame(loop,0.0,stations[12])
	var reflected_vertex: Dictionary=M.station_frame(mirrored,0.0,stations[12])
	check(not vertex_frame.is_empty() and not reflected_vertex.is_empty(),"circle vertex frames available")
	if not vertex_frame.is_empty() and not reflected_vertex.is_empty():
		check(absf(float(vertex_frame.curvature)-0.01)<0.00001 and absf(float(reflected_vertex.curvature)+0.01)<0.00001,"signed analytic circle curvature at vertices")
	print("METRIC_CIRCLE_DIAGNOSTIC ",JSON.stringify({"polygon_expected":expected,"sampled":frame.curvature,"reflected":other.curvature,"analytic":0.01,"tolerance":0.00001}))
	check(Vector2(frame.normal).distance_to(Vector2(-1.0,0.0))<0.00001,"circle inward left normal")
	check(is_zero_approx(M.three_point_curvature(Vector2(0,0),Vector2(5,0),Vector2(10,0))),"straight curvature zero")
	check(is_inf(M.three_point_curvature(Vector2.ZERO,Vector2.ZERO,Vector2(10,0))),"degenerate curvature rejected")
	var inner: Dictionary=M.constant_offset_lap(loop,2.0,10.0,2.0,2.0,0.5)
	var outer: Dictionary=M.constant_offset_lap(loop,-2.0,10.0,2.0,2.0,0.5)
	var reverse_inner: Dictionary=M.constant_offset_lap(mirrored,-2.0,10.0,2.0,2.0,0.5)
	check(bool(inner.get("accepted",false)) and bool(outer.get("accepted",false)) and bool(reverse_inner.get("accepted",false)),"circle offset paths valid")
	if bool(inner.get("accepted",false)) and bool(outer.get("accepted",false)) and bool(reverse_inner.get("accepted",false)):
		check(absf(float(inner.length_m)-TAU*98.0)<0.03 and absf(float(outer.length_m)-TAU*102.0)<0.03,"physical offset circle distances")
		check(absf(float(inner.length_m)-float(reverse_inner.length_m))<0.001,"mirrored offset length invariant")
		check(str(inner.width_status)=="unknown" and not bool(inner.sporting_ready),"no width inferred from centreline")
	var source: Dictionary=M.import_metric_csv("# x_m,y_m,w_tr_right_m,w_tr_left_m\n0,0,4,6\n100,0,5,7\n100,100,4,6\n0,100,3,5\n",400.0,"synthetic source")
	var indexed: Dictionary=M.station_loop(source.points_m,source.edges)
	check(not indexed.is_empty() and M.station_point(indexed,150.0).is_equal_approx(Vector2(100,50)),"source arc station uses original width coordinates")
	check(M.constant_offset_lap(indexed,-2.0,10.0,5.0,2.0,0.5).get("reason","")=="static_width","narrowest asymmetric edge vetoes fixed offset")
	check(M.station_loop([Vector2.ZERO,Vector2.ZERO,Vector2(1,0),Vector2(0,1)]).is_empty(),"duplicate station rejected")

# Audit all original TUM metric sources independently; no SVG width fusion.
func metric_station_audit(directory: String, manifest: Dictionary) -> void:
	var reports: Array=[]
	for row in manifest.tracks:
		var code: String=str(row.code)
		var source: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned TUM metric source")
		if source.is_empty():
			check(false,"station audit source available "+code)
			continue
		var loop: Dictionary=M.station_loop(source.points_m,source.edges)
		check(not loop.is_empty(),"source metric station index "+code)
		if loop.is_empty(): continue
		check(absf(float(loop.length_m)-float(source.length_m))<0.000001,"source stations preserved "+code)
		var frozen: PackedByteArray=var_to_bytes(loop)
		var arms: Array=[]
		for offset in [-2.0,0.0,2.0]:
			for window in [5.0,10.0,20.0]:
				var result: Dictionary=M.constant_offset_lap(loop,offset,window,5.0,2.0,0.5)
				check(not result.is_empty() and not bool(result.get("sporting_ready",true)),"diagnostic offset arm "+code)
				if bool(result.get("accepted",false)):
					check(float(result.length_m)>0.0 and is_finite(float(result.peak_path_curvature)),"finite diagnostic offset lap "+code)
				arms.append({"offset_m":offset,"window_m":window,"result":result})
		check(var_to_bytes(loop)==frozen,"station audit immutable "+code)
		reports.append({"code":code,"source_length_m":loop.length_m,"arms":arms})
	check(reports.size()==15,"all 15 source station audits")
	print("METRIC_STATION_REPORT ",JSON.stringify({"count":reports.size(),"tracks":reports,"quality":"sampled metric source geometry only","sporting_ready":false}))


func periodic_speed_fixture() -> void:
	var ds: PackedFloat64Array=PackedFloat64Array([100.0,100.0,100.0,100.0,100.0,100.0])
	var circle: PackedFloat64Array=PackedFloat64Array([0.01,0.01,0.01,0.01,0.01,0.01])
	var p: Dictionary=M.periodic_speed_profile(ds,circle,85.0,20.0,5.0,12.0)
	check(bool(p.get("accepted",false)),"periodic constant curvature envelope")
	if bool(p.get("accepted",false)):
		check(absf(float(p.time_s)-600.0/sqrt(2000.0))<0.000001,"analytic periodic circle time")
		for v in p.speed_mps: check(absf(float(v)-sqrt(2000.0))<0.000001,"analytic circle speed")
	var k: PackedFloat64Array=PackedFloat64Array([0.04,0.0,0.0,0.0,0.0,0.0])
	var dry: Dictionary=M.periodic_speed_profile(ds,k,85.0,20.0,5.0,12.0)
	var wet: Dictionary=M.periodic_speed_profile(ds,k,85.0,12.0,3.0,7.0)
	check(bool(dry.get("accepted",false)) and bool(wet.get("accepted",false)),"periodic braking and reduced grip envelopes")
	if bool(dry.get("accepted",false)) and bool(wet.get("accepted",false)):
		check(float(wet.time_s)>float(dry.time_s),"reduced grip increases lap time")
		check(float(dry.speed_mps[4])>float(dry.speed_mps[5]),"braking before seam")
		check(float(dry.speed_mps[5])<=sqrt(500.0)+0.000001 and float(dry.speed_mps[0])<=sqrt(500.0)+0.000001,"curve cap extends across seam")
		check(float(dry.max_ellipse_squared)<=1.0000001 and int(dry.braking_edges)>0,"combined envelope audited")
		var shifted: PackedFloat64Array=PackedFloat64Array([0.0,0.0,0.04,0.0,0.0,0.0])
		var rotation: Dictionary=M.periodic_speed_profile(ds,shifted,85.0,20.0,5.0,12.0)
		check(bool(rotation.get("accepted",false)) and absf(float(rotation.get("time_s",0.0))-float(dry.time_s))<0.000001,"rotation invariant periodic lap time")
	check(M.ellipse_utilization(100.0,120.0,10.0,0.0,20.0,1.0,2.0)==1.0,"pure longitudinal limit")
	check(M.ellipse_utilization(100.0,100.0,10.0,0.2,20.0,1.0,2.0)==1.0,"pure lateral limit")
	check(M.ellipse_utilization(100.0,120.0,10.0,0.1,20.0,1.0,2.0)>1.0,"combined demand rejects independent full budgets")
	check(M.periodic_speed_profile(ds,k,85.0,0.0,5.0,12.0).is_empty(),"zero lateral grip rejected")

func metric_speed_audit(directory: String, manifest: Dictionary) -> void:
	var reports: Array=[]
	var total_arms: int=0
	for row in manifest.tracks:
		var code: String=str(row.code)
		var source: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned TUM metric source")
		if source.is_empty():
			check(false,"speed audit source "+code)
			continue
		var loop: Dictionary=M.station_loop(source.points_m,source.edges)
		check(not loop.is_empty(),"speed audit station index "+code)
		if loop.is_empty(): continue
		var arms: Array=[]
		var frozen: PackedByteArray=var_to_bytes(loop)
		for offset in [-2.0,0.0,2.0]:
			for resolution in [5.0,2.5]:
				var path: Dictionary=M.constant_offset_lap(loop,offset,10.0,resolution,2.0,0.5,true)
				check(not path.is_empty(),"speed path calculated "+code)
				total_arms+=1
				var entry: Dictionary={"offset_m":offset,"sample_m":resolution,"path_accepted":bool(path.get("accepted",false))}
				if not entry.path_accepted:
					entry["reason"]=path.get("reason","missing")
					check(str(entry.reason)=="static_width","explicit width rejection "+code)
					arms.append(entry)
					continue
				var segments: PackedFloat64Array=path.segments_m
				var curvature: PackedFloat64Array=path.node_curvature
				var dry: Dictionary=M.periodic_speed_profile(segments,curvature,85.0,20.0,5.0,12.0)
				var wet: Dictionary=M.periodic_speed_profile(segments,curvature,85.0,12.0,3.0,7.0)
				check(bool(dry.get("accepted",false)) and bool(wet.get("accepted",false)),"audited full lap speed envelopes "+code+" "+str(offset)+" "+str(resolution))
				if bool(dry.get("accepted",false)) and bool(wet.get("accepted",false)):
					check(float(wet.time_s)>float(dry.time_s),"reduced grip slower "+code)
					for result in [dry,wet]:
						check(absf(float(result.length_m)-float(path.length_m))<0.000001 and float(result.max_ellipse_squared)<=1.0000001,"path length and combined grip preserved "+code)
					entry["dry_time_s"]=dry.time_s
					entry["wet_time_s"]=wet.time_s
					entry["dry_max_ellipse_squared"]=dry.max_ellipse_squared
					entry["wet_max_ellipse_squared"]=wet.max_ellipse_squared
					entry["dry_braking_edges"]=dry.braking_edges
					entry["dry_iterations"]=dry.iterations
					entry["wet_iterations"]=wet.iterations
					entry["path_length_m"]=path.length_m
				arms.append(entry)
		check(var_to_bytes(loop)==frozen,"speed audit source immutable "+code)
		reports.append({"code":code,"arms":arms})
	check(reports.size()==15 and total_arms==90,"complete periodic speed matrix")
	print("METRIC_SPEED_REPORT ",JSON.stringify({"count":reports.size(),"path_arms":total_arms,"tracks":reports,"quality":"synthetic vehicle limits on sampled reference geometry","sporting_ready":false}))


func fixed_support_fixture() -> void:
	# A regular polygon is held fixed; refinement changes only the solver grid.
	var pts: Array[Vector2]=[]
	for i in range(360):
		var a: float=TAU*float(i)/360.0
		pts.append(Vector2(cos(a),sin(a))*100.0)
	var loop: Dictionary=M.station_loop(pts)
	var path: Dictionary=M.fixed_support_path(loop,0.0,10.0,2.0,0.5)
	check(bool(path.get("accepted",false)),"fixed support circle path")
	if not bool(path.get("accepted",false)): return
	var frozen: PackedByteArray=var_to_bytes(path)
	var previous: float=0.0
	for n in [1,2,4]:
		var mesh: Dictionary=M.refine_fixed_support(path,n)
		check(not mesh.is_empty(),"fixed support subdivision")
		if mesh.is_empty(): continue
		var speed: Dictionary=M.periodic_speed_profile(mesh.segments_m,mesh.node_curvature,85.0,20.0,5.0,12.0,mesh.edge_bounds)
		check(bool(speed.get("accepted",false)),"fixed support circle speed")
		if bool(speed.get("accepted",false)):
			check(absf(float(speed.length_m)-float(path.length_m))<0.000001,"refinement conserves path length")
			if previous>0.0: check(absf(float(speed.time_s)-previous)<0.001,"circle time invariant to solver subdivision")
			previous=float(speed.time_s)
		for i in range(mesh.edge_bounds.size()):
			check(mesh.edge_bounds[i]==path.edge_bounds[i/n],"fixed edge bound repeated exactly")
	check(var_to_bytes(path)==frozen,"fixed path immutable")
	var ds: PackedFloat64Array=PackedFloat64Array([10.0,10.0,10.0])
	var k: PackedFloat64Array=PackedFloat64Array([0.01,0.0,0.0])
	check(M.periodic_speed_profile(ds,k,85.0,20.0,5.0,12.0,PackedFloat64Array([0.0,0.0,0.0])).is_empty(),"understated fixed bound rejected")

func fixed_support_audit(directory: String, manifest: Dictionary) -> void:
	var reports: Array=[]
	var complete: int=0
	var rejected: int=0
	var sensitive: int=0
	for row in manifest.tracks:
		var code: String=str(row.code)
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned TUM metric source")
		check(not src.is_empty(),"fixed support source "+code)
		if src.is_empty(): continue
		var loop: Dictionary=M.station_loop(src.points_m,src.edges)
		check(not loop.is_empty(),"fixed support stations "+code)
		if loop.is_empty(): continue
		var arms: Array=[]
		for offset in [-2.0,0.0,2.0]:
			var path: Dictionary=M.fixed_support_path(loop,offset,10.0,2.0,0.5)
			var entry: Dictionary={"offset_m":offset,"accepted":bool(path.get("accepted",false))}
			if not entry.accepted:
				entry["reason"]=path.get("reason","missing")
				check(str(entry.reason)=="static_width","explicit fixed path rejection "+code)
				rejected+=1
				arms.append(entry)
				continue
			var results: Array=[]
			var frozen: PackedByteArray=var_to_bytes(path)
			for n in [1,2,4]:
				var mesh: Dictionary=M.refine_fixed_support(path,n)
				check(not mesh.is_empty(),"fixed path mesh "+code)
				if mesh.is_empty(): continue
				var dry: Dictionary=M.periodic_speed_profile(mesh.segments_m,mesh.node_curvature,85.0,20.0,5.0,12.0,mesh.edge_bounds)
				var wet: Dictionary=M.periodic_speed_profile(mesh.segments_m,mesh.node_curvature,85.0,12.0,3.0,7.0,mesh.edge_bounds)
				check(bool(dry.get("accepted",false)) and bool(wet.get("accepted",false)),"fixed support combined envelope "+code)
				if not bool(dry.get("accepted",false)) or not bool(wet.get("accepted",false)): continue
				check(absf(float(dry.length_m)-float(path.length_m))<0.000001 and absf(float(wet.length_m)-float(path.length_m))<0.000001,"fixed path physical length unchanged "+code)
				check(float(wet.time_s)>float(dry.time_s) and float(dry.max_ellipse_squared)<=1.0000001 and float(wet.max_ellipse_squared)<=1.0000001,"fixed support physical audit "+code)
				results.append({"subdivisions":n,"segments":mesh.segments_m.size(),"dry_s":dry.time_s,"wet_s":wet.time_s,"dry_usage":dry.max_ellipse_squared,"wet_usage":wet.max_ellipse_squared})
			check(var_to_bytes(path)==frozen,"fixed support audit immutable "+code)
			entry["levels"]=results
			if results.size()==3:
				var dry_delta: float=absf(float(results[2].dry_s)-float(results[1].dry_s))/float(results[2].dry_s)
				var wet_delta: float=absf(float(results[2].wet_s)-float(results[1].wet_s))/float(results[2].wet_s)
				entry["fine_relative_delta"]=maxf(dry_delta,wet_delta)
				entry["resolution_diagnostic"]= "within_1_percent" if float(entry.fine_relative_delta)<=0.01 else "unresolved"
				if str(entry.resolution_diagnostic)=="unresolved": sensitive+=1
				complete+=1
			arms.append(entry)
		reports.append({"code":code,"arms":arms})
	check(reports.size()==15 and complete==43 and rejected==2,"complete fixed geometry resolution matrix")
	print("METRIC_FIXED_SUPPORT_REPORT ",JSON.stringify({"count":reports.size(),"complete_paths":complete,"width_rejected":rejected,"unresolved_resolution_paths":sensitive,"support_m":10.0,"resolution_diagnostic_threshold":0.01,"tracks":reports,"sporting_ready":false,"road_curvature_certified":false}))


func cubic_geometry_fixture() -> void:
	var line: Array=[Vector2(0,0),Vector2(1,0),Vector2(2,0),Vector2(3,0)]
	var straight: Dictionary=M.cubic_bounds(line,2)
	check(not straight.is_empty(),"continuous straight bound")
	if not straight.is_empty():
		check(float(straight.curvature_upper)<0.000001 and absf(float(straight.length_upper)-3.0)<0.000001 and absf(float(straight.length_lower)-3.0)<0.000001,"straight length and curvature")
	# r(u)=(u,u^2), maximum curvature 2 at u=0.
	var parabola: Array=[Vector2.ZERO,Vector2(1.0/3.0,0),Vector2(2.0/3.0,1.0/3.0),Vector2(1,1)]
	var mirror: Array=[]
	for p in parabola: mirror.append(Vector2(p.x,-p.y))
	var first: Dictionary=M.cubic_derivatives(parabola,0.0)
	var reflected: Dictionary=M.cubic_derivatives(mirror,0.0)
	check(not first.is_empty() and not reflected.is_empty(),"analytic parabola derivatives")
	if not first.is_empty() and not reflected.is_empty():
		check(absf(float(first.curvature)-2.0)<0.00001 and absf(float(reflected.curvature)+2.0)<0.00001,"analytic parabola and mirror curvature")
	var coarse: Dictionary=M.cubic_bounds(parabola,1)
	var fine: Dictionary=M.cubic_bounds(parabola,4)
	check(not coarse.is_empty() and not fine.is_empty(),"parabola subdivision bounds")
	if not coarse.is_empty() and not fine.is_empty():
		var exact_length: float=0.5*sqrt(5.0)+0.25*asinh(2.0)
		check(float(fine.curvature_upper)>=2.0 and float(fine.curvature_upper)<=float(coarse.curvature_upper)+0.00001,"parabola curvature bounded under refinement")
		check(float(fine.length_lower)<=exact_length+0.00001 and float(fine.length_upper)>=exact_length-0.00001,"analytic parabola arc length bracket")
		check(float(fine.length_upper)-float(fine.length_lower)<float(coarse.length_upper)-float(coarse.length_lower),"length bracket tightens")
	check(M.cubic_bounds([Vector2.ZERO,Vector2.ZERO,Vector2(1,0),Vector2(2,0)],4).is_empty(),"stationary derivative rejected")
	var circle: Array[Vector2]=[]
	for i in range(360):
		var theta: float=TAU*float(i)/360.0
		circle.append(Vector2(cos(theta),sin(theta))*100.0)
	var path: Dictionary=M.cubic_centerline(M.station_loop(circle))
	check(not path.is_empty(),"periodic cubic circle")
	if path.is_empty(): return
	var last: Dictionary=path.curves[-1]
	var next: Dictionary=path.curves[0]
	var ending: Dictionary=M.cubic_derivatives(last.control,1.0)
	var beginning: Dictionary=M.cubic_derivatives(next.control,0.0)
	check(not ending.is_empty() and not beginning.is_empty(),"periodic cubic seam derivatives")
	if not ending.is_empty() and not beginning.is_empty():
		var v0: Vector2=ending.derivative/float(last.station_span_m)
		var v1: Vector2=beginning.derivative/float(next.station_span_m)
		check(v0.distance_to(v1)<0.00001,"periodic C1 tangent continuity")

func cubic_reference_audit(directory: String, manifest: Dictionary) -> void:
	var reports: Array=[]
	for row in manifest.tracks:
		var code: String=str(row.code)
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned TUM metric source")
		check(not src.is_empty(),"continuous curve source "+code)
		if src.is_empty(): continue
		var path: Dictionary=M.cubic_centerline(M.station_loop(src.points_m,src.edges))
		check(not path.is_empty(),"continuous curve reconstruction "+code)
		if path.is_empty(): continue
		var frozen: PackedByteArray=var_to_bytes(path)
		var levels: Array=[]
		var max_deviation: float=0.0
		var max_join_error: float=0.0
		for i in range(path.curves.size()):
			var curve: Dictionary=path.curves[i]
			var next: Dictionary=path.curves[(i+1)%path.curves.size()]
			max_deviation=maxf(max_deviation,M.cubic_chord_deviation(curve.control))
			var end: Dictionary=M.cubic_derivatives(curve.control,1.0)
			var start: Dictionary=M.cubic_derivatives(next.control,0.0)
			check(not end.is_empty() and not start.is_empty(),"continuous curve knot derivatives "+code)
			if end.is_empty() or start.is_empty(): continue
			var a: Vector2=end.derivative/float(curve.station_span_m)
			var b: Vector2=start.derivative/float(next.station_span_m)
			max_join_error=maxf(max_join_error,a.distance_to(b))
		check(max_join_error<0.00001 and is_finite(max_deviation),"continuous curve C1 joins "+code)
		for depth in [1,3]:
			var unresolved: int=0
			var lower: float=0.0
			var upper: float=0.0
			var peak: float=0.0
			var bound: float=0.0
			for curve in path.curves:
				var b: Dictionary=M.cubic_bounds(curve.control,depth)
				if b.is_empty():
					unresolved+=1
					continue
				check(float(b.curvature_upper)+0.000001>=float(b.sampled_peak),"curvature bound covers evaluated points "+code)
				lower+=float(b.length_lower)
				upper+=float(b.length_upper)
				peak=maxf(peak,float(b.sampled_peak))
				bound=maxf(bound,float(b.curvature_upper))
			check(upper>=lower and is_finite(bound),"continuous curve length bracket "+code)
			levels.append({"depth":depth,"unresolved_edges":unresolved,"bounded_length_lower_m":lower,"bounded_length_upper_m":upper,"sampled_peak_curvature":peak,"curvature_upper_estimate":bound})
		check(var_to_bytes(path)==frozen,"continuous curve audit immutable "+code)
		reports.append({"code":code,"source_edges":path.curves.size(),"source_length_m":path.source_length_m,"control_hull_deviation_m":max_deviation,"max_c1_join_error":max_join_error,"levels":levels,"sporting_ready":false})
	check(reports.size()==15,"continuous reconstruction comparison all 15 sources")
	print("METRIC_CUBIC_REPORT ",JSON.stringify({"count":reports.size(),"tracks":reports,"quality":"C1 cubic model with numerical hull bounds; no survey or interval certification","width_transfer":false,"sporting_ready":false}))


func periodic_c2_fixture() -> void:
	# Nonuniform stations exercise the cyclic system, including the seam.
	var pts: Array[Vector2]=[]
	var mirrored: Array[Vector2]=[]
	for i in range(120):
		var a: float=TAU*float(i)/120.0
		var theta: float=a+0.15*sin(a)
		var p: Vector2=Vector2(cos(theta),sin(theta))*100.0
		pts.append(p)
		mirrored.append(Vector2(p.x,-p.y))
	var loop: Dictionary=M.station_loop(pts)
	var spline: Dictionary=M.periodic_c2_centerline(loop)
	var reflected: Dictionary=M.periodic_c2_centerline(M.station_loop(mirrored))
	check(not spline.is_empty() and not reflected.is_empty(),"nonuniform periodic C2 spline")
	if spline.is_empty() or reflected.is_empty(): return
	var joins: Dictionary=M.cubic_join_audit(spline)
	check(not joins.is_empty(),"C2 synthetic joins evaluated")
	if not joins.is_empty():
		check(float(joins.position_error_m)<0.00001 and float(joins.first_derivative_jump)<0.00001 and float(joins.second_derivative_jump_per_m)<0.00001 and float(joins.curvature_jump_per_m)<0.00001,"nonuniform periodic C2 continuity")
	var frozen: PackedByteArray=var_to_bytes(loop)
	var length_lo: float=0.0
	var length_hi: float=0.0
	for i in range(spline.curves.size()):
		var curve: Dictionary=spline.curves[i]
		var opposite: Dictionary=reflected.curves[i]
		for u in [0.0,0.5,1.0]:
			var a: Dictionary=M.cubic_derivatives(curve.control,u)
			var b: Dictionary=M.cubic_derivatives(opposite.control,u)
			check(not a.is_empty() and not b.is_empty(),"C2 circle derivative")
			if a.is_empty() or b.is_empty(): continue
			check(absf(float(a.curvature)-0.01)<0.00002,"C2 circle curvature approximation")
			check(absf(float(a.curvature)+float(b.curvature))<0.0000001,"C2 reflection symmetry")
		var bounds: Dictionary=M.cubic_bounds(curve.control,3)
		check(not bounds.is_empty(),"C2 circle bounded")
		if bounds.is_empty(): continue
		length_lo+=float(bounds.length_lower)
		length_hi+=float(bounds.length_upper)
	check(absf((length_lo+length_hi)*0.5-TAU*100.0)<0.01,"C2 circle length approximation")
	check(var_to_bytes(loop)==frozen,"C2 source immutable")
	# Moving the seam must not alter the solution on the same source edge.
	var rotated: Array[Vector2]=[]
	for i in range(pts.size()): rotated.append(pts[(i+37)%pts.size()])
	var shifted: Dictionary=M.periodic_c2_centerline(M.station_loop(rotated))
	check(not shifted.is_empty(),"C2 rotated seam")
	if not shifted.is_empty():
		for i in range(pts.size()):
			var a: Array=spline.curves[(i+37)%pts.size()].control
			var b: Array=shifted.curves[i].control
			for j in range(4): check(Vector2(a[j]).distance_to(Vector2(b[j]))<0.00001,"C2 seam rotation invariant")

func c2_reference_audit(directory: String, manifest: Dictionary) -> void:
	var reports: Array=[]
	for row in manifest.tracks:
		var code: String=str(row.code)
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned TUM metric source")
		check(not src.is_empty(),"C2 reference source "+code)
		if src.is_empty(): continue
		var loop: Dictionary=M.station_loop(src.points_m,src.edges)
		var frozen: PackedByteArray=var_to_bytes(loop)
		var c1: Dictionary=M.cubic_centerline(loop)
		var c2: Dictionary=M.periodic_c2_centerline(loop)
		check(not c1.is_empty() and not c2.is_empty(),"both periodic spline models "+code)
		if c1.is_empty() or c2.is_empty(): continue
		var j1: Dictionary=M.cubic_join_audit(c1)
		var j2: Dictionary=M.cubic_join_audit(c2)
		check(not j1.is_empty() and not j2.is_empty(),"both spline join audits "+code)
		if j1.is_empty() or j2.is_empty(): continue
		check(float(j2.position_error_m)<0.001 and float(j2.first_derivative_jump)<0.00001 and float(j2.second_derivative_jump_per_m)<0.00001 and float(j2.curvature_jump_per_m)<0.00001,"C2 numerical continuity every source knot "+code)
		check(float(j2.curvature_jump_per_m)<=float(j1.curvature_jump_per_m)+0.00001,"C2 curvature continuity not worse "+code)
		var lo: float=0.0
		var hi: float=0.0
		var peak: float=0.0
		var unresolved: int=0
		for curve in c2.curves:
			var b: Dictionary=M.cubic_bounds(curve.control,3)
			if b.is_empty():
				unresolved+=1
				continue
			check(float(b.curvature_upper)+0.000001>=float(b.sampled_peak),"C2 hull bound covers evaluated points "+code)
			lo+=float(b.length_lower)
			hi+=float(b.length_upper)
			peak=maxf(peak,float(b.curvature_upper))
		check(is_finite(lo) and is_finite(hi) and hi>=lo and is_finite(peak),"C2 bounded subset finite "+code)
		check(var_to_bytes(loop)==frozen,"C2 reference immutable "+code)
		reports.append({"code":code,"c1":j1,"c2":j2,"source_length_m":loop.length_m,"c2_bounded_length_lower_m":lo,"c2_bounded_length_upper_m":hi,"c2_curvature_upper_estimate":peak,"unresolved_edges":unresolved,"iterations":c2.iterations,"normalized_residual":c2.normalized_residual,"sporting_ready":false})
	check(reports.size()==15,"C2 comparative audit all 15 metric sources")
	print("METRIC_C2_REPORT ",JSON.stringify({"count":reports.size(),"tracks":reports,"quality":"periodic C2 interpolation comparison, no survey or width certification","sporting_ready":false}))



func cubic_precision_fixture() -> void:
	# Near-straight local control points from a float32 approximation of
	# Montreal C1 edge zero (pinned TUM coordinates). Keep as regression.
	var control: Array=[Vector2.ZERO,Vector2(0.36791297793388367,-1.6245466470718384),Vector2(0.7357776165008545,-3.2491040229797363),Vector2(1.103192925453186,-4.873763084411621)]
	var frozen: PackedByteArray=var_to_bytes(control)
	var old: Dictionary=M.cubic_bounds(control,3)
	var revised: Dictionary=M.cubic_bounds_float64(control,3)
	check(not old.is_empty() and not revised.is_empty(),"near-straight precision regression bounds")
	if old.is_empty() or revised.is_empty(): return
	var peak32: float=0.0
	var peak64: float=0.0
	for i in range(257):
		var u: float=float(i)/256.0
		var p: Dictionary=M.cubic_derivatives(control,u)
		var k: float=M.cubic_curvature_float64(control,u)
		check(not p.is_empty() and is_finite(k),"near-straight independent precision probes")
		if p.is_empty() or not is_finite(k): continue
		peak32=maxf(peak32,absf(float(p.curvature)))
		peak64=maxf(peak64,absf(k))
	check(peak32<=float(revised.curvature_upper)+0.000001 and peak64<=float(revised.curvature_upper)+0.000001,"float64 bound covers original probes at unchanged tolerance")
	check(var_to_bytes(control)==frozen,"precision correction preserves curve controls")
	var parabola: Array=[Vector2.ZERO,Vector2(1.0/3.0,0),Vector2(2.0/3.0,1.0/3.0),Vector2(1,1)]
	var analytic: Dictionary=M.cubic_bounds_float64(parabola,4)
	check(not analytic.is_empty(),"float64 parabola bound")
	if not analytic.is_empty():
		var length: float=0.5*sqrt(5.0)+0.25*asinh(2.0)
		check(float(analytic.curvature_upper)>=2.0 and float(analytic.length_lower)<=length+0.00001 and float(analytic.length_upper)>=length-0.00001,"float64 analytic curvature and length bounds")
	check(M.cubic_bounds_float64([Vector2.ZERO,Vector2.ZERO,Vector2(1,0),Vector2(2,0)],3).is_empty(),"float64 stationary derivative veto")
	print("METRIC_CUBIC_PRECISION_REPORT ",JSON.stringify({"old_bound":old.curvature_upper,"new_bound":revised.curvature_upper,"probe_float32_peak":peak32,"probe_float64_peak":peak64,"tolerance":0.000001,"controls_unchanged":true}))

func cubic_speed_fixture() -> void:
	var points: Array[Vector2]=[]
	var reflected: Array[Vector2]=[]
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		points.append(Vector2(cos(angle),sin(angle))*100.0)
		reflected.append(Vector2(cos(angle),-sin(angle))*100.0)
	var path: Dictionary=M.periodic_c2_centerline(M.station_loop(points))
	var mirror: Dictionary=M.periodic_c2_centerline(M.station_loop(reflected))
	var a: Dictionary=M.cubic_speed_path(path)
	var b: Dictionary=M.cubic_speed_path(mirror)
	check(bool(a.get("accepted",false)) and bool(b.get("accepted",false)),"continuous circle speed path and mirror")
	if not bool(a.get("accepted",false)) or not bool(b.get("accepted",false)): return
	check(float(a.length_upper_m)>=float(a.length_m) and float(a.length_upper_m)-float(a.length_m)<0.01,"continuous circle arc length bracket")
	check(absf(float(a.length_m)-TAU*100.0)<0.01,"continuous circle arc length")
	var aa: Dictionary=M.refine_fixed_support(a,4)
	var bb: Dictionary=M.refine_fixed_support(b,4)
	if aa.is_empty() or bb.is_empty():
		check(false,"continuous circle mesh refinement")
		return
	var dry: Dictionary=M.periodic_speed_profile(aa.segments_m,aa.node_curvature,85.0,20.0,5.0,12.0,aa.edge_bounds)
	var reverse: Dictionary=M.periodic_speed_profile(bb.segments_m,bb.node_curvature,85.0,20.0,5.0,12.0,bb.edge_bounds)
	check(bool(dry.get("accepted",false)) and bool(reverse.get("accepted",false)),"continuous circle speed envelopes")
	if bool(dry.get("accepted",false)) and bool(reverse.get("accepted",false)):
		check(absf(float(dry.time_s)-TAU*100.0/sqrt(2000.0))<0.03,"continuous circle analytical time approximation")
		check(absf(float(dry.time_s)-float(reverse.time_s))<0.00001,"continuous speed mirror invariant")
		check(not bool(dry.sporting_ready) and str(a.width_status)=="unverified_continuous_geometry","no geometry certification by speed")
	var invalid: Dictionary=path.duplicate(true)
	invalid.curves[0].control=[Vector2.ZERO,Vector2.ZERO,Vector2(1,0),Vector2(2,0)]
	check(str(M.cubic_speed_path(invalid).get("reason",""))=="unresolved_cubic_edge","unresolved curve vetoes full lap")

func cubic_speed_audit(directory: String, manifest: Dictionary) -> void:
	var reports: Array=[]
	var solves: int=0
	var unresolved: int=0
	var sensitivity: int=0
	for row in manifest.tracks:
		var code: String=str(row.code)
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned TUM metric source")
		check(not src.is_empty(),"continuous speed source "+code)
		if src.is_empty(): continue
		var loop: Dictionary=M.station_loop(src.points_m,src.edges)
		var frozen: PackedByteArray=var_to_bytes(loop)
		var models: Array=[]
		for model in ["C1","C2"]:
			var geometry: Dictionary=M.cubic_centerline(loop) if model=="C1" else M.periodic_c2_centerline(loop)
			var path: Dictionary=M.cubic_speed_path(geometry)
			var entry: Dictionary={"model":model,"accepted":bool(path.get("accepted",false))}
			if not entry.accepted:
				unresolved+=1
				entry["reason"]=path.get("reason","invalid")
				entry["edge"]=path.get("edge",-1)
				for key in ["sample","bound","probe_float32","probe_float64"]:
					if path.has(key): entry[key]=path[key]
				models.append(entry)
				continue
			var immutable: PackedByteArray=var_to_bytes(path)
			entry["length_lower_m"]=path.length_m
			entry["length_upper_m"]=path.length_upper_m
			entry["peak_edge_curvature"]=path.peak_edge_curvature
			entry["max_edge_length_bracket_m"]=path.max_edge_length_bracket_m
			var levels: Array=[]
			for n in [1,2,4]:
				var mesh: Dictionary=M.refine_fixed_support(path,n)
				check(not mesh.is_empty(),"continuous mesh available "+code+" "+model)
				if mesh.is_empty(): continue
				var dry: Dictionary=M.periodic_speed_profile(mesh.segments_m,mesh.node_curvature,85.0,20.0,5.0,12.0,mesh.edge_bounds)
				var wet: Dictionary=M.periodic_speed_profile(mesh.segments_m,mesh.node_curvature,85.0,12.0,3.0,7.0,mesh.edge_bounds)
				check(bool(dry.get("accepted",false)) and bool(wet.get("accepted",false)),"continuous grip envelopes "+code+" "+model)
				if not bool(dry.get("accepted",false)) or not bool(wet.get("accepted",false)): continue
				check(float(wet.time_s)>float(dry.time_s) and float(dry.max_ellipse_squared)<=1.0000001 and float(wet.max_ellipse_squared)<=1.0000001,"continuous combined grip audit "+code+" "+model)
				check(absf(float(dry.length_m)-float(path.length_m))<0.000001 and absf(float(wet.length_m)-float(path.length_m))<0.000001,"continuous lower arc length preserved "+code+" "+model)
				solves+=2
				levels.append({"subdivisions":n,"dry_s":dry.time_s,"wet_s":wet.time_s,"dry_usage":dry.max_ellipse_squared,"wet_usage":wet.max_ellipse_squared})
			check(var_to_bytes(path)==immutable,"continuous speed mesh immutable "+code+" "+model)
			entry["levels"]=levels
			if levels.size()==3:
				var delta: float=maxf(absf(float(levels[2].dry_s)-float(levels[1].dry_s))/float(levels[2].dry_s),absf(float(levels[2].wet_s)-float(levels[1].wet_s))/float(levels[2].wet_s))
				entry["fine_relative_delta"]=delta
				if delta>0.01: sensitivity+=1
			models.append(entry)
		check(var_to_bytes(loop)==frozen,"continuous speed source immutable "+code)
		reports.append({"code":code,"models":models})
	check(reports.size()==15,"continuous speed all 15 circuits")
	check(unresolved==0 and solves==180,"complete continuous speed matrix without unresolved edges")
	check(sensitivity==0,"continuous speed resolution diagnostic within one percent")
	print("METRIC_CUBIC_SPEED_REPORT ",JSON.stringify({"count":reports.size(),"speed_solves":solves,"unresolved_paths":unresolved,"resolution_sensitive_paths":sensitivity,"tracks":reports,"quality":"cubic lower arc-length diagnostic with numerical curvature bounds; no survey or width certification","sporting_ready":false}))


func lateral_candidate_fixture() -> void:
	var points: Array[Vector2]=[]
	var samples: Array=[]
	var lap: float=0.0
	for i in range(120):
		var theta: float=TAU*float(i)/120.0
		points.append(Vector2(cos(theta),sin(theta))*100.0)
	for i in range(points.size()):
		samples.append({"s":lap,"left":6.0,"right":6.0})
		lap+=points[i].distance_to(points[(i+1)%points.size()])
	var loop: Dictionary=M.station_loop(points,M.width_profile(lap,samples,"synthetic circle"))
	check(not loop.is_empty(),"variable line synthetic width source")
	if loop.is_empty(): return
	var frozen: PackedByteArray=var_to_bytes(loop)
	var center: Dictionary=M.evaluate_lateral_candidate(loop,"center",0.0)
	var inside: Dictionary=M.evaluate_lateral_candidate(loop,"constant",1.0)
	var outside: Dictionary=M.evaluate_lateral_candidate(loop,"constant",-1.0)
	var variable: Dictionary=M.evaluate_lateral_candidate(loop,"curvature",1.5)
	check(bool(center.get("accepted",false)) and bool(inside.get("accepted",false)) and bool(outside.get("accepted",false)) and bool(variable.get("accepted",false)),"circle candidate envelopes")
	if bool(center.get("accepted",false)) and bool(inside.get("accepted",false)) and bool(outside.get("accepted",false)):
		check(float(inside.levels[1].dry_s)<float(center.levels[1].dry_s) and float(outside.levels[1].dry_s)>float(center.levels[1].dry_s),"analytic circle inside/outside time ordering")
		center["id"]="center"
		inside["id"]="inside"
		outside["id"]="outside"
		var selection: Dictionary=M.select_lateral_candidate([center,inside,outside],"dry")
		check(str(selection.get("id",""))=="inside","circle candidate selection based on physical time")
	var too_wide: Dictionary=M.evaluate_lateral_candidate(loop,"constant",5.0)
	check(str(too_wide.get("reason",""))=="source_tube_width","continuous source tube veto")
	check(var_to_bytes(loop)==frozen,"candidate generation preserves original source")
	# Even a faster fine-grid candidate is rejected if coarse comparison
	# disagrees or the benefit does not exceed the diagnostic noise guard.
	var baseline: Dictionary={"id":"center","accepted":true,"resolution_ready":true,"levels":[{"dry_s":100.1},{"dry_s":100.0}],"dry_error_s":0.1}
	var noise: Dictionary={"id":"noise","accepted":true,"resolution_ready":true,"levels":[{"dry_s":100.05},{"dry_s":99.95}],"dry_error_s":0.1}
	check(str(M.select_lateral_candidate([baseline,noise],"dry").get("id",""))=="center","noise-sized gain not selected")


func phase_response_fixture() -> void:
	var pts: Array[Vector2]=[]
	var mirror: Array[Vector2]=[]
	for i in range(120):
		var theta: float=TAU*float(i)/120.0
		var p: Vector2=Vector2(cos(theta)*120.0,sin(theta)*70.0)
		pts.append(p)
		mirror.append(Vector2(p.x,-p.y))
	var loop: Dictionary=M.station_loop(pts)
	var reflected: Dictionary=M.station_loop(mirror)
	var original: Dictionary=M.lateral_candidate(loop,"curvature",1.5)
	var zero: Dictionary=M.lateral_candidate(loop,"curvature",1.5,30.0,0.0)
	var early: Dictionary=M.lateral_candidate(loop,"curvature",1.5,30.0,20.0)
	var late: Dictionary=M.lateral_candidate(loop,"curvature",1.5,30.0,-20.0)
	var mirrored: Dictionary=M.lateral_candidate(reflected,"curvature",1.5,30.0,20.0)
	check(not original.is_empty() and not zero.is_empty() and not early.is_empty() and not late.is_empty() and not mirrored.is_empty(),"phase response ellipse candidates")
	if original.is_empty() or zero.is_empty() or early.is_empty() or late.is_empty() or mirrored.is_empty(): return
	check(var_to_bytes(original)==var_to_bytes(zero),"zero phase identical to previous API")
	var changed: float=0.0
	for i in range(pts.size()):
		var frame: Dictionary=M.station_frame(loop,float(loop.stations_m[i])+20.0,30.0)
		var expected: float=1.5*tanh(30.0*float(frame.curvature))
		check(absf(float(early.offsets_m[i])-expected)<0.0000001,"shifted response keeps original station correspondence")
		check(absf(float(early.offsets_m[i])+float(mirrored.offsets_m[i]))<0.000001,"shifted response mirror sign")
		changed=maxf(changed,absf(float(early.offsets_m[i])-float(late.offsets_m[i])))
	check(changed>0.01,"early and late response distinct")
	check(M.lateral_candidate(loop,"constant",1.0,30.0,20.0).is_empty(),"phase not valid for fixed displacement")
	check(M.lateral_candidate(loop,"curvature",1.5,30.0,float(loop.length_m)).is_empty(),"out of range phase rejected")
	var incumbent: Dictionary={"id":"incumbent","accepted":true,"resolution_ready":true,"levels":[{"dry_s":99.1},{"dry_s":99.0}],"dry_error_s":0.1}
	var noise: Dictionary={"id":"noise","accepted":true,"resolution_ready":true,"levels":[{"dry_s":99.05},{"dry_s":98.95}],"dry_error_s":0.1}
	var better: Dictionary={"id":"better","accepted":true,"resolution_ready":true,"levels":[{"dry_s":98.1},{"dry_s":98.0}],"dry_error_s":0.1}
	var disagree: Dictionary={"id":"disagree","accepted":true,"resolution_ready":true,"levels":[{"dry_s":99.2},{"dry_s":97.0}],"dry_error_s":2.2}
	check(str(M.select_phase_candidate(incumbent,[noise,disagree],"dry").get("id",""))=="incumbent","phase selection retains incumbent against noise and disagreement")
	check(str(M.select_phase_candidate(incumbent,[noise,better,disagree],"dry").get("id",""))=="better","phase selection accepts robust gain")


func exit_response_fixture() -> void:
	check(M.exit_weight_from_curvature(0.02,0.02)==0.0,"constant curvature no exit bias")
	check(M.exit_weight_from_curvature(0.01,0.02)==0.0,"increasing curvature no exit bias")
	check(absf(M.exit_weight_from_curvature(0.03,0.01)-0.648)<0.0000001,"declining curvature smoothstep")
	check(M.exit_weight_from_curvature(-0.03,-0.01)==M.exit_weight_from_curvature(0.03,0.01),"exit weight reflection invariant")
	check(M.exit_weight_from_curvature(INF,0.0)<0.0,"invalid exit input rejected")
	var pts: Array[Vector2]=[]
	var mirrored: Array[Vector2]=[]
	for i in range(120):
		var theta: float=TAU*float(i)/120.0
		var p: Vector2=Vector2(cos(theta)*120.0,sin(theta)*70.0)
		pts.append(p)
		mirrored.append(Vector2(p.x,-p.y))
	var loop: Dictionary=M.station_loop(pts)
	var reflected: Dictionary=M.station_loop(mirrored)
	var frozen: PackedByteArray=var_to_bytes(loop)
	var baseline: Dictionary=M.lateral_candidate(loop,"curvature",1.5)
	var explicit_zero: Dictionary=M.lateral_candidate(loop,"curvature",1.5,30.0,0.0,0.0)
	var reduce: Dictionary=M.lateral_candidate(loop,"curvature",1.5,30.0,0.0,-0.5)
	var increase: Dictionary=M.lateral_candidate(loop,"curvature",1.5,30.0,0.0,0.5)
	var mirror: Dictionary=M.lateral_candidate(reflected,"curvature",1.5,30.0,0.0,0.5)
	check(not baseline.is_empty() and not reduce.is_empty() and not increase.is_empty() and not mirror.is_empty(),"exit-biased ellipse candidates")
	if baseline.is_empty() or reduce.is_empty() or increase.is_empty() or mirror.is_empty(): return
	check(var_to_bytes(baseline)==var_to_bytes(explicit_zero),"zero exit bias preserves prior response")
	var changed: int=0
	var unchanged: int=0
	for i in range(pts.size()):
		var weight: float=M.corner_exit_weight(loop,float(loop.stations_m[i]),30.0)
		check(weight>=0.0 and weight<=1.0,"bounded exit weight")
		var offset: float=baseline.offsets_m[i]
		check(absf(float(reduce.offsets_m[i])-offset*(1.0-0.5*weight))<0.0000001,"reduced exit displacement formula")
		check(absf(float(increase.offsets_m[i])-offset*(1.0+0.5*weight))<0.0000001,"increased exit displacement formula")
		check(absf(float(increase.offsets_m[i])+float(mirror.offsets_m[i]))<0.000001,"exit-biased response reflection")
		if weight>0.01: changed+=1
		if weight==0.0:
			unchanged+=1
			check(float(increase.offsets_m[i])==offset and float(reduce.offsets_m[i])==offset,"non-exit station unchanged")
	check(changed>0 and unchanged>0,"localized response rather than whole-lap shift")
	check(M.lateral_candidate(loop,"curvature",1.5,30.0,20.0,0.5).is_empty(),"phase and exit bias not combined in this experiment")
	check(M.lateral_candidate(loop,"curvature",1.5,30.0,0.0,0.6).is_empty(),"exit bias out of bounds rejected")
	check(var_to_bytes(loop)==frozen,"exit response preserves source")


func offensive_corridor_fixture() -> void:
	check(M.attack_pulse(0.0,0.0,1000.0)==1.0 and M.attack_pulse(995.0,0.0,1000.0)==1.0,"attack pulse wraps seam")
	check(M.attack_pulse(60.0,0.0,1000.0)==0.0 and M.attack_pulse(940.0,0.0,1000.0)==0.0,"attack pulse compact support")
	check(absf(M.attack_pulse(40.0,0.0,1000.0)-0.5)<0.0000001,"attack quintic midpoint")
	var points: Array[Vector2]=[]
	var wide: Array=[]
	var narrow: Array=[]
	var lap: float=0.0
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		points.append(Vector2(cos(angle),sin(angle))*100.0)
	for i in range(points.size()):
		wide.append({"s":lap,"left":8.0,"right":8.0})
		narrow.append({"s":lap,"left":3.0,"right":3.0})
		lap+=points[i].distance_to(points[(i+1)%points.size()])
	var loop: Dictionary=M.station_loop(points,M.width_profile(lap,wide,"synthetic wide"))
	var blocked: Dictionary=M.station_loop(points,M.width_profile(lap,narrow,"synthetic narrow"))
	var baseline: Dictionary=M.lateral_candidate(loop,"center",0.0)
	check(not baseline.is_empty(),"offensive synthetic incumbent")
	if baseline.is_empty(): return
	var frozen: PackedByteArray=var_to_bytes(loop)
	var reference: PackedByteArray=var_to_bytes(baseline)
	for side in [-1,1]:
		var curve: Dictionary=M.offensive_candidate(loop,baseline,0.0,side)
		check(not curve.is_empty(),"offensive synthetic curve")
		if curve.is_empty(): continue
		var corridor: Dictionary=M.attack_corridor_audit(loop,baseline,curve,0.0,side,2.5)
		check(bool(corridor.get("accepted",false)),"wide source reserves equal-station corridor across seam")
		check(not bool(M.attack_corridor_audit(loop,baseline,curve,0.0,-side,2.5).get("accepted",false)),"wrong side rejected")
		var result: Dictionary=M.evaluate_offensive_candidate(loop,baseline,0.0,side)
		check(bool(result.get("accepted",false)) and bool(result.get("resolution_ready",false)),"wide offensive candidate physical audit")
		var refused: Dictionary=M.evaluate_offensive_candidate(blocked,baseline,0.0,side)
		check(str(refused.get("reason",""))=="source_tube_width","narrow source veto before speed evaluation")
	check(not bool(M.attack_corridor_audit(loop,baseline,baseline,0.0,1,2.5).get("accepted",false)),"overlapping reference corridor rejected")
	check(var_to_bytes(loop)==frozen and var_to_bytes(baseline)==reference,"offensive source and incumbent immutable")


func defensive_pair_fixture() -> void:
	var points: Array[Vector2]=[]
	var reflected: Array[Vector2]=[]
	var wide: Array=[]
	var narrow: Array=[]
	var lap: float=0.0
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		var p: Vector2=Vector2(cos(angle),sin(angle))*100.0
		points.append(p)
		reflected.append(Vector2(p.x,-p.y))
	for i in range(points.size()):
		wide.append({"s":lap,"left":8.0,"right":8.0})
		narrow.append({"s":lap,"left":2.6,"right":8.0})
		lap+=points[i].distance_to(points[(i+1)%points.size()])
	var loop: Dictionary=M.station_loop(points,M.width_profile(lap,wide,"synthetic wide defense"))
	var mirror_loop: Dictionary=M.station_loop(reflected,M.width_profile(lap,wide,"synthetic mirrored defense"))
	var blocked: Dictionary=M.station_loop(points,M.width_profile(lap,narrow,"synthetic narrow defense"))
	var base: Dictionary=M.lateral_candidate(loop,"center",0.0)
	var mirrored_base: Dictionary=M.lateral_candidate(mirror_loop,"center",0.0)
	check(not base.is_empty() and not mirrored_base.is_empty(),"defensive pair baseline")
	if base.is_empty() or mirrored_base.is_empty(): return
	var frozen: PackedByteArray=var_to_bytes(loop)
	var frozen_base: PackedByteArray=var_to_bytes(base)
	var a: Dictionary=M.defensive_pair(loop,base,0.0,1,1.375)
	var b: Dictionary=M.defensive_pair(mirror_loop,mirrored_base,0.0,-1,1.375)
	check(bool(a.get("accepted",false)) and bool(b.get("accepted",false)),"wide mirrored defensive pair passes")
	if bool(a.get("accepted",false)) and bool(b.get("accepted",false)):
		check(bool(a.resolution_ready) and bool(b.resolution_ready),"defensive pair convergence")
		check(float(a.corridor.minimum_projected_separation_m)>=2.5,"defensive pair reserves opponent space")
		check(absf(float(a.defender.levels[1].dry_s)-float(b.defender.levels[1].dry_s))<0.00001,"defensive pair mirror defender time")
		check(absf(float(a.rival.levels[1].dry_s)-float(b.rival.levels[1].dry_s))<0.00001,"defensive pair mirror rival time")
		check(not bool(a.sporting_ready),"spatial reservation is not sporting defense")
	var veto: Dictionary=M.defensive_pair(blocked,base,0.0,1,1.0)
	check(str(veto.get("reason",""))=="source_tube_width" and str(veto.get("blocked_car",""))=="rival","rival room veto even when defender fits")
	check(M.defensive_pair(loop,base,0.0,1,2.75).is_empty(),"zero opponent shift outside experiment")
	check(var_to_bytes(loop)==frozen and var_to_bytes(base)==frozen_base,"defensive pair immutable inputs")


func predictive_duel_fixture() -> void:
	var a: Dictionary={"x":0.0,"y":0.0,"tx":1.0,"ty":0.0}
	var b: Dictionary={"x":0.0,"y":3.0,"tx":1.0,"ty":0.0}
	check(absf(M.oriented_margin(a,b)-0.5)<0.0000001,"oriented parallel body gap")
	check(M.oriented_margin(a,a)<0.0,"oriented overlapping body veto")
	var points: Array[Vector2]=[]
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		points.append(Vector2(cos(angle),sin(angle))*100.0)
	var loop: Dictionary=M.station_loop(points)
	var inner: Dictionary=M.lateral_candidate(loop,"constant",2.0)
	var outer: Dictionary=M.lateral_candidate(loop,"constant",-2.0)
	# Explicit synthetic pace difference only for analytical positive-control
	# fixture. Reference circuits always use identical default grip/speed.
	var slow: Dictionary=M.timed_candidate(loop,outer,"dry",20.0)
	var fast: Dictionary=M.timed_candidate(loop,inner,"dry",30.0)
	check(not slow.is_empty() and not fast.is_empty(),"timed synthetic lanes")
	if slow.is_empty() or fast.is_empty(): return
	var frozen: PackedByteArray=var_to_bytes([slow,fast])
	for station in [-7.0,0.0,11.0,float(loop.length_m)+3.0]:
		var pose: Dictionary=M.timed_pose(slow,M.station_clock_time(slow,station))
		check(not pose.is_empty() and absf(float(pose.get("s",INF))-float(station))<0.000001,"clock inversion including seam")
	var pass_result: Dictionary=M.predictive_duel(slow,fast,0.0,-8.0,2.0)
	check(bool(pass_result.get("accepted",false)) and str(pass_result.get("outcome",""))=="projected_clearance","synthetic faster separated lane clears same rival")
	var no_pass: Dictionary=M.predictive_duel(slow,slow,0.0,-15.0,2.0)
	check(bool(no_pass.get("accepted",false)) and str(no_pass.get("outcome",""))=="no_clearance","same pace does not invent pass")
	var blocked: Dictionary=M.predictive_duel(slow,slow,0.0,0.0,2.0)
	check(str(blocked.get("reason",""))=="initial_body_margin_veto","initial overlap veto")
	var catch: Dictionary=M.predictive_duel(slow,M.timed_candidate(loop,outer,"dry",30.0),0.0,-8.0,2.0)
	check(not bool(catch.get("accepted",false)) and str(catch.get("reason","")) in ["body_margin_veto","clearance_not_certified"],"same-lane closing sweep veto before pass")
	var inside_pass: Dictionary=M.inside_prediction(slow,fast,0.0,1,0.0,8.0,2.0)
	check(bool(inside_pass.get("inside_witness",{}).get("completed",false)),"synthetic inside lane complete clearance positive control")
	var wrong_side: Dictionary=M.inside_prediction(slow,fast,0.0,-1,0.0,8.0,2.0)
	check(bool(wrong_side.get("accepted",false)) and not bool(wrong_side.get("inside_witness",{}).get("completed",true)),"outside pass cannot count as inside pass")
	var inside_no_pass: Dictionary=M.inside_prediction(slow,slow,0.0,1,0.0,15.0,2.0)
	check(bool(inside_no_pass.get("accepted",false)) and not bool(inside_no_pass.get("inside_witness",{}).get("completed",true)),"inside classification requires clearance")
	var inside_blocked: Dictionary=M.inside_prediction(slow,M.timed_candidate(loop,outer,"dry",30.0),0.0,1,0.0,8.0,2.0)
	check(not bool(inside_blocked.get("accepted",false)) and not inside_blocked.has("inside_witness"),"inside classifier cannot bypass safety veto")
	check(var_to_bytes(inside_pass)==var_to_bytes(M.inside_prediction(slow,fast,0.0,1,0.0,8.0,2.0)),"inside prediction deterministic")
	# Synthetic sign-label controls, not a reference circuit pass.
	var outside_pass: Dictionary=M.outside_prediction(slow,fast,0.0,-1,0.0,8.0,2.0)
	check(bool(outside_pass.get("outside_witness",{}).get("completed",false)),"synthetic outside label complete clearance positive control")
	var outside_wrong: Dictionary=M.outside_prediction(slow,fast,0.0,1,0.0,8.0,2.0)
	check(bool(outside_wrong.get("accepted",false)) and not bool(outside_wrong.get("outside_witness",{}).get("completed",true)),"inside label cannot count as outside pass")
	var outside_no_pass: Dictionary=M.outside_prediction(slow,slow,0.0,1,0.0,15.0,2.0)
	check(bool(outside_no_pass.get("accepted",false)) and not bool(outside_no_pass.get("outside_witness",{}).get("completed",true)),"outside classification requires clearance")
	var outside_blocked: Dictionary=M.outside_prediction(slow,M.timed_candidate(loop,outer,"dry",30.0),0.0,1,0.0,8.0,2.0)
	check(not bool(outside_blocked.get("accepted",false)) and not outside_blocked.has("outside_witness"),"outside classifier cannot bypass safety veto")
	check(M.outside_prediction(slow,fast,0.0,0,0.0,8.0,2.0).is_empty(),"invalid outside side rejected")
	check(var_to_bytes(outside_pass)==var_to_bytes(M.outside_prediction(slow,fast,0.0,-1,0.0,8.0,2.0)),"outside prediction deterministic")
	check(var_to_bytes([slow,fast])==frozen,"timed prediction immutable profiles")
	check(var_to_bytes(pass_result)==var_to_bytes(M.predictive_duel(slow,fast,0.0,-8.0,2.0)),"deterministic timed prediction")


func divebomb_braking_fixture() -> void:
	# Synthetic clock verifies extraction only, not racing geometry.
	var clock: Dictionary={"stations":PackedFloat64Array([0,20,40,60,80,100,120,140,160]),"speed":PackedFloat64Array([20,20,20,18,15,15,20,20]),"distances":PackedFloat64Array([20,20,20,20,20,20,20,20]),"lap_m":160.0}
	var frozen: PackedByteArray=var_to_bytes(clock)
	var run: Dictionary=M.braking_run(clock,100.0)
	check(bool(run.get("available",false)) and float(run.get("onset_m",-1.0))==40.0 and float(run.get("end_m",-1.0))==80.0 and float(run.get("speed_loss_mps",-1.0))==5.0,"complete braking run extraction")
	var seam: Dictionary=M.braking_run(clock,260.0)
	check(bool(seam.get("available",false)) and float(seam.get("onset_m",-1.0))==200.0 and float(seam.get("end_m",-1.0))==240.0,"braking run periodic station")
	var flat: Dictionary=clock.duplicate(true)
	flat["speed"]=PackedFloat64Array([20,20,20,20,20,20,20,20])
	check(not bool(M.braking_run(flat,100.0).get("available",true)),"no braking not invented")
	check(M.late_brake_order(2.0,0.3,1.0,1.0,1.3,8.0),"synthetic later braking closing order")
	check(not M.late_brake_order(-2.0,0.3,1.0,1.0,1.3,8.0),"earlier station veto")
	check(not M.late_brake_order(2.0,-0.3,1.0,1.3,1.0,8.0),"earlier time veto")
	check(not M.late_brake_order(2.0,0.3,-1.0,1.0,1.3,8.0),"no closing veto")
	check(not M.late_brake_order(2.0,0.3,1.0,7.8,8.1,8.0),"outside horizon veto")
	check(var_to_bytes(clock)==frozen,"braking observation immutable")

func switchback_witness_fixture() -> void:
	var events: Array=[
		{"t_s":0.0,"outside":true,"inside":false,"rear":true,"rear_interval":false,"exit_overlap":false},
		{"t_s":0.1,"outside":false,"inside":false,"rear":true,"rear_interval":true,"exit_overlap":false},
		{"t_s":0.2,"outside":false,"inside":true,"rear":true,"rear_interval":true,"exit_overlap":false},
		{"t_s":0.3,"outside":false,"inside":true,"rear":false,"rear_interval":false,"exit_overlap":true}]
	var frozen: PackedByteArray=var_to_bytes(events)
	check(bool(M.switchback_witness(events,true).get("completed",false)),"synthetic ordered witness classification positive control")
	check(not bool(M.switchback_witness(events,false).get("completed",true)),"cross and overlap without full pass not complete")
	var unsafe: Array=events.duplicate(true)
	unsafe[1]["rear_interval"]=false
	check(not bool(M.switchback_witness(unsafe,true).get("completed",true)),"unproven rear interval vetoes switchback witness")
	var no_overlap: Array=events.duplicate(true)
	no_overlap[3]["exit_overlap"]=false
	check(not bool(M.switchback_witness(no_overlap,true).get("completed",true)),"missing exit overlap not a switchback")
	check(var_to_bytes(events)==frozen,"switchback witness immutable")
	var pts: Array[Vector2]=[]
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		pts.append(Vector2(cos(angle),sin(angle))*100.0)
	var loop: Dictionary=M.station_loop(pts)
	var base: Dictionary=M.lateral_candidate(loop,"center",0.0)
	var a: Dictionary=M.switchback_curve(loop,base,0.0,1)
	var b: Dictionary=M.switchback_curve(loop,base,0.0,-1)
	check(not a.is_empty() and not b.is_empty(),"switchback pulse geometry across seam")
	if a.is_empty() or b.is_empty(): return
	check(absf(float(a.offsets_m[0]))<0.0000001 and absf(float(b.offsets_m[0]))<0.0000001,"switchback curves cross at seam")
	for i in range(pts.size()):
		check(absf(float(a.offsets_m[i])+float(b.offsets_m[i]))<0.0000001,"opposing pulse symmetry")
	var ja: Dictionary=M.cubic_join_audit(a)
	var jb: Dictionary=M.cubic_join_audit(b)
	check(not ja.is_empty() and not jb.is_empty() and float(ja.curvature_jump_per_m)<0.00001 and float(jb.curvature_jump_per_m)<0.00001,"switchback C2 continuity")

func advanced_switchback_fixture() -> void:
	var lap: float=600.0
	for station in [-100.0,-20.0,0.0,20.0,60.0]:
		check(absf(M.extended_switchback_exit(station,0.0,lap)-M.attack_pulse(station,40.0,lap))<0.000000001,"extended exit preserves approach pulse")
	check(M.extended_switchback_exit(80.0,0.0,lap)==1.0 and M.extended_switchback_exit(100.0,0.0,lap)==1.0,"extended exit holds corridor")
	check(absf(M.extended_switchback_exit(120.0,0.0,lap)-0.5)<0.000000001 and M.extended_switchback_exit(140.0,0.0,lap)==0.0,"extended exit smooth return")
	check(M.extended_switchback_exit(680.0,0.0,lap)==1.0 and M.extended_switchback_exit(-520.0,0.0,lap)==1.0,"extended exit periodic seam")
	check(M.extended_switchback_exit(0.0,0.0,200.0)<0.0,"short loop rejected")
	var pts: Array[Vector2]=[]
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		pts.append(Vector2(cos(angle),sin(angle))*100.0)
	var loop: Dictionary=M.station_loop(pts)
	var base: Dictionary=M.lateral_candidate(loop,"center",0.0)
	var frozen: PackedByteArray=var_to_bytes([loop,base])
	var original: Dictionary=M.switchback_curve(loop,base,0.0,-1)
	var extended: Dictionary=M.switchback_curve(loop,base,0.0,-1,true)
	check(not original.is_empty() and not extended.is_empty(),"extended candidate geometry")
	if original.is_empty() or extended.is_empty(): return
	var changed: int=0
	for i in range(pts.size()):
		var station: float=loop.stations_m[i]
		if station<=60.0 or station>=140.0:
			check(absf(float(original.offsets_m[i])-float(extended.offsets_m[i]))<0.000000001,"unchanged source knots outside exit extension")
		elif absf(float(original.offsets_m[i])-float(extended.offsets_m[i]))>0.000001:
			changed+=1
	check(changed>0,"extended exit actually changes source geometry")
	var joins: Dictionary=M.cubic_join_audit(extended)
	check(not joins.is_empty() and float(joins.curvature_jump_per_m)<0.00001,"extended exit C2 continuity")
	check(var_to_bytes([loop,base])==frozen,"extended exit source immutable")
	check(var_to_bytes(extended)==var_to_bytes(M.switchback_curve(loop,base,0.0,-1,true)),"extended exit deterministic")

func opportunity_frame(time: float,cars: Array) -> Dictionary:
	return {"time":time,"track":{"code":"LAB","lap_km":1.0},"profile":"lab","running":true,"finished":false,"cars":cars}

func opportunity_row(result: Dictionary,id: int) -> Dictionary:
	for row in result.get("observations",[]):
		if int(row.car_id)==id: return row
	return {}

func judgement_car(id: int,progress: float,bold: bool) -> Dictionary:
	return {"id":id,"progress":progress,"risk_tolerance":100.0 if bold else 0.0,"skill":100.0 if bold else 50.0,"spatial_awareness":100.0 if bold else 50.0,"wear":0.0,"driver_soul":{"version":"3.0","initiative":1.0 if bold else 0.0,"confidence":1.0 if bold else 0.0,"pressure":0.0 if bold else 1.0,"focus":1.0 if bold else 0.5}}

func judgement_history(bold: bool,wet: float=0.0) -> Array:
	var frames: Array=[]
	for i in range(3):
		var frame: Dictionary=opportunity_frame(30.0+float(i)*0.5,[judgement_car(1,0.90+float(i)*0.030,bold),judgement_car(2,0.917+float(i)*0.029,true)])
		frame["weather"]={"wetness_factor":wet}
		frames.append(frame)
	return frames

func judgement_row(result: Dictionary,id: int) -> Dictionary:
	for row in result.get("judgements",[]):
		if int(row.car_id)==id: return row
	return {}

func choice_control_prediction(kind: String,clearance: float) -> Dictionary:
	var result: Dictionary={"accepted":true,"sporting_ready":false,"minimum_margin_lower_m":0.2,"initial_relative_m":-15.0,"final_relative_m":8.0,"forward_body_clearance_m":clearance,"horizon_s":8.0,"certified_intervals":80,"outcome":"projected_clearance"}
	if kind=="switchback":
		result["switchback"]={"cross_behind":true,"exit_overlap":true,"completed":true,"sporting_ready":false}
	else:
		result[kind+"_witness"]={kind+"_overlap":true,"other_overlap":false,"completed":true,"sporting_ready":false}
	return result

func multi_car_fixture() -> void:
	var points: Array[Vector2]=[]
	var widths: Array=[]
	var lap: float=0.0
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		points.append(Vector2(cos(angle),sin(angle))*100.0)
	for i in range(points.size()):
		widths.append({"s":lap,"left":8.0,"right":8.0})
		lap+=points[i].distance_to(points[(i+1)%points.size()])
	var loop: Dictionary=M.station_loop(points,M.width_profile(lap,widths,"synthetic roster"))
	var curve: Dictionary=M.lateral_candidate(loop,"center",0.0)
	var audit: Dictionary=M.evaluate_candidate_curve(loop,curve)
	check(bool(audit.get("accepted",false)) and bool(audit.get("resolution_ready",false)),"multi-car physical clock audit")
	var clock: Dictionary=M.timed_candidate(loop,curve,"dry")
	check(not clock.is_empty(),"multi-car real timed clock")
	if clock.is_empty(): return
	var roster: Array=[{"id":1,"station_m":lap-15.0,"clock":clock},{"id":2,"station_m":lap+10.0,"clock":clock},{"id":3,"station_m":lap+35.0,"clock":clock}]
	var frozen: PackedByteArray=var_to_bytes(roster)
	var good: Dictionary=Multi037.certify(roster,[1,2,3],2.0)
	check(str(good.status)=="roster_certified" and int(good.get("safe_pairs",0))==3,"all three pairs certified across seam")
	var reordered: Array=roster.duplicate()
	reordered.reverse()
	check(var_to_bytes(good)==var_to_bytes(Multi037.certify(reordered,[3,1,2],2.0)),"roster order independence")
	var bad: Array=roster.duplicate(true)
	bad[2].station_m=lap+13.0
	var blocked: Dictionary=Multi037.certify(bad,[1,2,3],2.0)
	check(str(blocked.status)=="roster_veto" and int(blocked.get("safe_pairs",0))==2 and int(blocked.get("veto_pairs",0))==1,"third car vetoes safe primary pair")
	check(blocked.get("pairs",[]).size()==3,"all pairs examined even after veto")
	var missing: Dictionary=Multi037.certify(roster,[1,2,3,4],2.0)
	check(str(missing.status)=="unresolved","missing expected car fails closed")
	var duplicate: Array=roster.duplicate(true)
	duplicate[2].id=2
	check(str(Multi037.certify(duplicate,[1,2,3],2.0).status)=="unresolved","duplicate id rejected")
	var four: Array=roster.duplicate()
	four.append({"id":4,"station_m":lap+60.0,"clock":clock})
	var four_result: Dictionary=Multi037.certify(four,[1,2,3,4],2.0)
	check(str(four_result.status)=="roster_certified" and int(four_result.get("safe_pairs",0))==6,"four cars all six pairs")
	check(not bool(good.motion_authorized) and not bool(good.sporting_ready) and var_to_bytes(roster)==frozen,"roster passive immutable")
	print("METRIC_MULTI_CAR_FIXTURE ",JSON.stringify({"three_safe_pairs":good.get("safe_pairs",0),"third_car_vetoes":blocked.get("veto_pairs",0),"four_safe_pairs":four_result.get("safe_pairs",0),"motion_authorized":false,"sporting_ready":false}))

func safe_abort_fixture() -> void:
	check(Abort036.return_weight(0.0)==1.0 and Abort036.return_weight(40.0)==0.0 and absf(Abort036.return_weight(20.0)-0.5)<0.000000001,"abort quintic taper endpoints")
	var points: Array[Vector2]=[]
	var widths: Array=[]
	var lap: float=0.0
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		points.append(Vector2(cos(angle),sin(angle))*100.0)
	for i in range(points.size()):
		widths.append({"s":lap,"left":8.0,"right":8.0})
		lap+=points[i].distance_to(points[(i+1)%points.size()])
	var loop: Dictionary=M.station_loop(points,M.width_profile(lap,widths,"synthetic abort"))
	var incumbent: Dictionary=M.lateral_candidate(loop,"center",0.0)
	var start: float=lap-30.0
	var active: Dictionary=M.offensive_candidate(loop,incumbent,lap,1)
	var frozen: PackedByteArray=var_to_bytes([loop,incumbent,active])
	var returning: Dictionary=Abort036.return_curve(loop,incumbent,active,start)
	check(not returning.is_empty(),"return curve across lap seam")
	if returning.is_empty(): return
	var audit: Dictionary=M.evaluate_candidate_curve(loop,returning)
	check(bool(audit.get("accepted",false)) and bool(audit.get("resolution_ready",false)),"return candidate geometric and physical audit")
	var upstream: int=0
	var tapered: int=0
	for i in range(loop.stations_m.size()):
		var distance: float=fposmod(float(loop.stations_m[i])-start,lap)
		if distance>lap*0.5:
			check(absf(float(returning.offsets_m[i])-float(active.offsets_m[i]))<0.000000001,"upstream knots retained")
			if absf(float(active.offsets_m[i]))>0.001: upstream+=1
		elif distance>=40.0:
			check(absf(float(returning.offsets_m[i]))<0.000000001,"return knots on incumbent")
			if absf(float(active.offsets_m[i]))>0.001: tapered+=1
	check(upstream>0 and tapered>0,"nontrivial upstream and removed offsets")
	var clock: Dictionary=M.timed_candidate(loop,incumbent,"dry")
	check(not clock.is_empty(),"abort rear proof clock")
	if clock.is_empty(): return
	var rear: Dictionary=Abort036.rear_certificate(clock,clock,lap+25.0,lap,2.0)
	check(bool(rear.get("certified",false)) and int(rear.get("intervals",0))==20,"positive continuous rear proof on actual clocks")
	var overlap: Dictionary=Abort036.rear_certificate(clock,clock,lap+3.0,lap,2.0)
	check(not bool(overlap.get("certified",true)),"overlap cannot be certified rear")
	check(var_to_bytes([loop,incumbent,active])==frozen and var_to_bytes(returning)==var_to_bytes(Abort036.return_curve(loop,incumbent,active,start)),"abort return immutable deterministic")
	print("METRIC_SAFE_ABORT_FIXTURE ",JSON.stringify({"rear_positive":rear.get("certified",false),"overlap_negative":not bool(overlap.get("certified",true)),"curve_audit":audit.get("accepted",false),"motion_authorized":false,"sporting_ready":false}))

func defensive_intelligence_fixture() -> void:
	var defender: Dictionary=judgement_car(2,0.95,true)
	defender["defense_aggression"]=65.0
	var dry: Dictionary={"wetness_factor":0.0}
	var wet: Dictionary={"wetness_factor":1.0}
	var frozen: PackedByteArray=var_to_bytes([defender,dry,wet])
	var early: Dictionary=Defense035.policy(defender,15.0,dry,1)
	check(bool(early.propose),"early defensive policy positive")
	check(not bool(Defense035.policy(defender,11.5,dry,1).propose),"late defense prohibited at boundary")
	check(not bool(Defense035.policy(defender,36.0,dry,1).propose),"early defense distance bounded")
	var prior: Dictionary={"move_committed":true,"defender_id":2,"attacker_id":1}
	check(str(Defense035.policy(defender,15.0,dry,1,prior).reason)=="hold_established_line","no second defensive move")
	check(str(Defense035.policy(defender,15.0,dry,3,prior).reason)=="hold_established_line","rival change cannot reset move allowance")
	var worn: Dictionary=defender.duplicate(true)
	worn.wear=100.0
	worn.spatial_awareness=60.0
	check(bool(Defense035.policy(worn,15.0,dry,1).propose) and not bool(Defense035.policy(worn,15.0,wet,1).propose),"existing low grip caution veto")
	var passive: Dictionary=defender.duplicate(true)
	passive.defense_aggression=40.0
	check(not bool(Defense035.policy(passive,15.0,dry,1).propose),"driver-specific defensive reluctance")
	check(not bool(Defense035.policy(defender,15.0,dry,2).propose),"self defense rejected")
	check(not bool(early.motion_authorized) and not bool(early.sporting_ready),"defense policy cannot authorize motion")
	check(var_to_bytes([defender,dry,wet])==frozen and early==Defense035.policy(defender,15.0,dry,1),"defense policy deterministic immutable")
	print("METRIC_DEFENSIVE_INTELLIGENCE_FIXTURE ",JSON.stringify({"early_proposed":early.propose,"late_proposed":false,"motion_authorized":false,"sporting_ready":false}))

func maneuver_choice_fixture() -> void:
	# Scripted unit controls for the reducer, NOT observed overtakes.
	var arms: Array=[]
	for kind in ["inside","outside","switchback"]:
		arms.append({"kind":kind,"status":"completed","prediction":choice_control_prediction(kind,2.0 if kind=="inside" else 1.0)})
	var frozen: PackedByteArray=var_to_bytes(arms)
	var decision: Dictionary=ManeuverChoice.choose(true,arms,15.0)
	check(str(decision.choice)=="inside" and not bool(decision.motion_authorized),"choose greatest certified clearance")
	var reversed: Array=arms.duplicate(true)
	reversed.reverse()
	check(decision==ManeuverChoice.choose(true,reversed,15.0),"maneuver choice independent of input order")
	check(str(ManeuverChoice.choose(false,arms,15.0).choice)=="wait","cautious driver can wait despite completed predictions")
	var vetoed: Array=arms.duplicate(true)
	vetoed[0].status="safety_veto"
	vetoed[0].prediction={"accepted":false,"reason":"body_margin_veto"}
	check(str(ManeuverChoice.choose(true,vetoed,15.0).choice)=="outside","safety veto outranks larger clearance")
	var mismatch: Array=arms.duplicate(true)
	mismatch[0].status="initial_mismatch"
	mismatch[1].status="geometric_veto"
	check(str(ManeuverChoice.choose(true,mismatch,15.0).choice)=="switchback","matched certified switchback considered")
	var unknown: Array=arms.duplicate(true)
	unknown[0].prediction.minimum_margin_lower_m=0.0
	check(str(ManeuverChoice.choose(true,unknown,15.0).choice)=="wait","unresolved proof forces wait")
	var no_pass: Array=arms.duplicate(true)
	for item in no_pass:
		item.status="safe_no_completion"
		var key: String="switchback" if item.kind=="switchback" else str(item.kind)+"_witness"
		item.prediction[key].completed=false
		item.prediction.outcome="no_clearance"
	check(str(ManeuverChoice.choose(true,no_pass,15.0).choice)=="wait","safe but incomplete maneuver is not an overtake")
	check(var_to_bytes(arms)==frozen,"maneuver reducer immutable")
	print("METRIC_MANEUVER_CHOICE_FIXTURE ",JSON.stringify({"scripted_controls":true,"motion_authorized":false,"sporting_ready":false}))

func individual_driver_fixture() -> void:
	var bold: Array=judgement_history(true)
	var cautious: Array=judgement_history(false)
	var frozen: PackedByteArray=var_to_bytes([bold,cautious])
	var b: Dictionary=Judgement.assess(bold)
	var c: Dictionary=Judgement.assess(cautious)
	var br: Dictionary=judgement_row(b,1)
	var cr: Dictionary=judgement_row(c,1)
	check(bool(b.get("valid",false)) and bool(c.get("valid",false)) and bool(br.get("observed_opportunity",false)) and bool(cr.get("observed_opportunity",false)),"same observed opportunity for contrasting fictional profiles")
	check(bool(br.get("planning_ready",false)) and not bool(cr.get("planning_ready",true)),"individual patience differentiates identical motion")
	check(float(br.get("evidence_s",-1.0))==1.0 and float(cr.get("evidence_s",-1.0))==1.0,"same measured evidence despite different decisions")
	check(not bool(b.get("motion_authorized",true)) and not bool(b.get("sporting_ready",true)),"driver judgement cannot authorize motion")
	var wet: Dictionary=judgement_row(Judgement.assess(judgement_history(true,1.0)),1)
	check(float(wet.policy.required_evidence_s)>float(br.policy.required_evidence_s) and float(wet.policy.required_closing_mps)>float(br.policy.required_closing_mps),"rain increases caution")
	var stressed: Array=bold.duplicate(true)
	stressed[-1].cars[0].driver_soul.pressure=1.0
	stressed[-1].cars[0].driver_soul.confidence=0.0
	var pressure: Dictionary=judgement_row(Judgement.assess(stressed),1)
	check(float(pressure.policy.caution)>float(br.policy.caution),"existing emotion changes judgement without physics")
	var worn: Array=bold.duplicate(true)
	worn[-1].cars[0].wear=100.0
	check(float(judgement_row(Judgement.assess(worn),1).policy.caution)>float(br.policy.caution),"wear increases judgement caution")
	var close: Array=bold.duplicate(true)
	close[-1].cars[1].progress=float(close[-1].cars[0].progress)+0.005
	var veto: Dictionary=judgement_row(Judgement.assess(close),1)
	check(str(veto.get("reason",""))=="observer_veto" and not bool(veto.get("planning_ready",true)),"maximum boldness cannot override proximity veto")
	var changed: Array=bold.duplicate(true)
	for frame in changed: frame.cars.append(judgement_car(3,float(frame.cars[1].progress)+0.01,true))
	changed[-1].cars[2].progress=float(changed[-1].cars[0].progress)+0.010
	var rival_veto: Dictionary=judgement_row(Judgement.assess(changed),1)
	check(not bool(rival_veto.get("planning_ready",true)) and float(rival_veto.get("evidence_s",-1.0))==0.0,"rival switch clears evidence")
	var invalid: Array=bold.duplicate(true)
	invalid[-1].time=invalid[-2].time
	check(not bool(Judgement.assess(invalid).get("valid",true)),"duplicate snapshot rejected")
	var bad_traits: Array=bold.duplicate(true)
	bad_traits[-1].cars[0].risk_tolerance=101.0
	check(str(judgement_row(Judgement.assess(bad_traits),1).get("reason",""))=="invalid_driver_traits","out of range trait fails closed")
	check(var_to_bytes([bold,cautious])==frozen and var_to_bytes(b)==var_to_bytes(Judgement.assess(bold)),"judgement deterministic immutable")
	print("METRIC_INDIVIDUAL_DRIVER_FIXTURE ",JSON.stringify({"bold_ready":br.get("planning_ready",false),"cautious_ready":cr.get("planning_ready",true),"bold_policy":br.get("policy",{}),"cautious_policy":cr.get("policy",{}),"motion_authorized":false,"sporting_ready":false}))

func adaptive_line_fixture() -> void:
	var points: Array[Vector2]=[]
	var wide: Array=[]
	var narrow: Array=[]
	var lap: float=0.0
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		points.append(Vector2(cos(angle),sin(angle))*100.0)
	for i in range(points.size()):
		wide.append({"s":lap,"left":8.0,"right":8.0})
		narrow.append({"s":lap,"left":3.0,"right":3.0})
		lap+=points[i].distance_to(points[(i+1)%points.size()])
	var loop: Dictionary=M.station_loop(points,M.width_profile(lap,wide,"synthetic wide"))
	var blocked: Dictionary=M.station_loop(points,M.width_profile(lap,narrow,"synthetic narrow"))
	var incumbent: Dictionary=M.lateral_candidate(loop,"center",0.0)
	var frozen: PackedByteArray=var_to_bytes([loop,incumbent])
	var slow: Dictionary=Adaptive.target_context(loop,lap-30.0,20.0)
	var fast: Dictionary=Adaptive.target_context(loop,lap-30.0,60.0)
	var moved: Dictionary=Adaptive.target_context(loop,lap+70.0,20.0)
	check(not slow.is_empty() and not fast.is_empty() and not moved.is_empty(),"adaptive metric context")
	if slow.is_empty() or fast.is_empty() or moved.is_empty(): return
	check(absf(float(slow.target_distance_m)-60.0)<0.000001 and float(fast.reach_m)==180.0,"speed-dependent forward reach")
	check(absf(float(moved.target_station_m)-float(slow.target_station_m)-100.0)<0.000001,"position-dependent target across seam")
	check(float(fast.target_distance_m)>=60.0 and float(fast.target_distance_m)<=180.0,"target stays in forward support")
	var observation: Dictionary={"opportunity":true,"sporting_ready":false,"center_gap_m":15.0,"closing_mps":2.0,"observed_speed_mps":20.0}
	var proposal: Dictionary=Adaptive.plan(loop,incumbent,lap-30.0,observation,"dry")
	check(bool(proposal.get("valid",false)) and not bool(proposal.get("motion_authorized",true)) and proposal.get("arms",[]).size()==2,"adaptive two audited sides, no motion")
	for arm in proposal.get("arms",[]):
		check(bool(arm.accepted) and bool(arm.resolution_ready),"wide adaptive positive control")
	var veto: Dictionary=Adaptive.plan(blocked,incumbent,lap-30.0,observation,"wet")
	check(veto.get("arms",[]).size()==2,"narrow adaptive two sides evaluated")
	for arm in veto.get("arms",[]):
		check(not bool(arm.accepted) and str(arm.reason)=="source_tube_width","narrow adaptive veto")
	var absent: Dictionary=observation.duplicate()
	absent["opportunity"]=false
	check(Adaptive.plan(loop,incumbent,lap-30.0,absent,"dry").is_empty(),"no observed opportunity no adaptive proposal")
	check(Adaptive.plan(loop,incumbent,lap-30.0,observation,"invalid").is_empty(),"invalid condition rejected")
	check(var_to_bytes([loop,incumbent])==frozen,"adaptive immutable inputs")
	check(var_to_bytes(proposal)==var_to_bytes(Adaptive.plan(loop,incumbent,lap-30.0,observation,"dry")),"adaptive deterministic")

func physical_wake_fixture() -> void:
	var car: Dictionary={"id":1,"longitudinal_069_mps":90.0,"tire":"Médio","wear":0.0,"pace":"Normal"}
	var curve: Dictionary={"legacy_factor":1.0,"load":0.0,"mean":0.0,"ahead_load":0.0,"progress":0.0,"corners":[],"power_delivery_070":{"drs_active":false,"kers_power_kw":60.0}}
	var weather: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var tow: Dictionary={"source_id":2,"tow_fraction":0.014,"dirty_fraction":0.0}
	var frozen: PackedByteArray=var_to_bytes([car,curve,weather,tow])
	var result: Dictionary=PhysicalWake.compare(car,curve,50.0,5000.0,0.2,weather,tow)
	check(bool(result.get("valid",false)),"physical wake valid force proposal")
	if result.is_empty(): return
	check(absf(float(result.drag_saved_n)-0.08*float(result.clean[WakePower.KEY].aero_drag_n))<0.000001,"tow reduces drag by existing physical coefficient")
	check(absf(float(result.downforce_lost_n))<0.000001,"pure tow no downforce change")
	# At 90 m/s the reference V8 is in top gear and is power-limited,
	# unlike 80 m/s where the reference acceleration ceiling binds.
	var clean_force: Dictionary=result.clean[WakeVehicle.KEY]
	var wake_force: Dictionary=result.wake[WakeVehicle.KEY]
	check(float(clean_force.target_speed_mps)>float(clean_force.proposed_speed_mps) and float(wake_force.target_speed_mps)==float(clean_force.target_speed_mps),"same target with real headroom")
	check(float(result.delta_speed_mps)>0.0 and float(result.delta_distance_m)>0.0,"power-limited straight gains through force proposal")
	check(float(wake_force.net_force_n)>float(clean_force.net_force_n),"positive gain follows net force")
	check(absf(float(result.delta_speed_mps)-(float(wake_force.net_force_n)-float(clean_force.net_force_n))*0.2/float(clean_force.mass_before_kg))<0.000001,"speed delta follows F/m with no shift")
	check(absf(float(result.delta_distance_m)-0.5*float(result.delta_speed_mps)*0.2)<0.000001,"distance delta follows integrated acceleration")
	# Preserve the original failed case as a negative control: less
	# resistance alone does not justify a gain when the rate cap binds.
	var capped_car: Dictionary=car.duplicate(true)
	capped_car[WakeLong.KEY]=80.0
	var capped: Dictionary=PhysicalWake.compare(capped_car,curve,50.0,5000.0,0.2,weather,tow)
	check(bool(capped.get("valid",false)) and float(capped.get("drag_saved_n",0.0))>0.0 and absf(float(capped.get("delta_speed_mps",INF)))<0.000001 and absf(float(capped.get("delta_distance_m",INF)))<0.000001,"rate-limited straight does not manufacture gain")
	var cruise: Dictionary=PhysicalWake.compare(car,curve,5000.0/90.0,5000.0,0.2,weather,tow)
	check(bool(cruise.get("valid",false)) and float(cruise.get("drag_saved_n",0.0))>0.0 and absf(float(cruise.get("delta_speed_mps",INF)))<0.000001,"target-limited cruise does not manufacture gain")
	check(float(result.clean[WakePower.KEY].kers_allocated_kw)==0.0 and float(result.wake[WakePower.KEY].kers_allocated_kw)==0.0,"no experimental KERS debit or offer")
	check(not bool(result.legacy_pace_adjustment_applied) and not bool(result.motion_authorized),"no double-counted pace or sporting motion")
	check(var_to_bytes([car,curve,weather,tow])==frozen and var_to_bytes(result)==var_to_bytes(PhysicalWake.compare(car,curve,50.0,5000.0,0.2,weather,tow)),"force comparison deterministic immutable")
	var clean: Dictionary=PhysicalWake.compare(car,curve,50.0,5000.0,0.2,weather,{"source_id":-1})
	check(bool(clean.get("valid",false)) and clean.get("clean",{})==clean.get("wake",{}),"zero wake exact proposal equivalence")
	var dirty_car: Dictionary=car.duplicate(true)
	dirty_car[WakeLong.KEY]=55.0
	var corner: Dictionary=curve.duplicate(true)
	corner["load"]=0.5
	corner["ahead_load"]=0.5
	corner["mean"]=0.5
	var dirty: Dictionary=PhysicalWake.compare(dirty_car,corner,80.0,5000.0,0.2,weather,{"source_id":2,"tow_fraction":0.0,"dirty_fraction":0.020})
	check(bool(dirty.get("valid",false)),"dirty air force proposal")
	if not dirty.is_empty():
		check(absf(float(dirty.downforce_lost_n)-0.12*float(dirty.clean[WakeTyre.KEY].downforce_n))<0.000001,"dirty air reduces downforce by existing physical coefficient")
		check(float(dirty.wake[WakeTyre.KEY].lateral_capacity_mps2)<float(dirty.clean[WakeTyre.KEY].lateral_capacity_mps2),"dirty air reduces lateral grip")
		check(absf(float(dirty.drag_saved_n))<0.000001,"pure dirty air no drag reward")
	var drs_curve: Dictionary=curve.duplicate(true)
	drs_curve.power_delivery_070.drs_active=true
	var drs: Dictionary=PhysicalWake.compare(car,drs_curve,50.0,5000.0,0.2,weather,tow)
	check(bool(drs.get("valid",false)) and absf(float(drs.clean[WakePower.KEY].aero_drag_n)-0.85*float(result.clean[WakePower.KEY].aero_drag_n))<0.000001 and absf(float(drs.drag_saved_n)-0.08*float(drs.clean[WakePower.KEY].aero_drag_n))<0.000001,"DRS held equal, multiplicative drag factors")
	check(PhysicalWake.compare(car,curve,50.0,5000.0,0.2,weather,{"source_id":1,"tow_fraction":0.014}).is_empty(),"self wake rejected")
	check(PhysicalWake.compare(car,curve,50.0,5000.0,0.2,weather,{"source_id":2,"tow_fraction":0.02}).is_empty(),"unbounded tow rejected")
	print("METRIC_PHYSICAL_WAKE_FIXTURE ",JSON.stringify({"drag_saved_n":result.drag_saved_n,"delta_speed_mps":result.delta_speed_mps,"delta_distance_m":result.delta_distance_m,"dirty_downforce_lost_n":dirty.get("downforce_lost_n",-1.0),"motion_authorized":false,"sporting_ready":false}))

func dynamic_opportunity_fixture() -> void:
	# Real observed relative motion, not a commanded pace advantage.
	var previous: Dictionary=opportunity_frame(30.0,[{"id":1,"progress":0.95},{"id":2,"progress":0.98}])
	var current: Dictionary=opportunity_frame(30.5,[{"id":1,"progress":0.98},{"id":2,"progress":1.0}])
	var frozen: PackedByteArray=var_to_bytes([previous,current])
	var result: Dictionary=Opportunity.observe(previous,current)
	var row: Dictionary=opportunity_row(result,1)
	check(bool(result.get("valid",false)) and bool(row.get("opportunity",false)) and absf(float(row.get("closing_mps",0.0))-20.0)<0.000001,"same-rival closing across lap seam")
	check(not bool(result.get("motion_authorized",true)) and not bool(result.get("sporting_ready",true)),"observer cannot authorize motion")
	check(var_to_bytes([previous,current])==frozen and var_to_bytes(result)==var_to_bytes(Opportunity.observe(previous,current)),"opportunity observer deterministic immutable")
	var reversed: Dictionary=current.duplicate(true)
	reversed.cars.reverse()
	check(var_to_bytes(result)==var_to_bytes(Opportunity.observe(previous,reversed)),"opportunity order invariance")
	var no_close: Dictionary=current.duplicate(true)
	no_close.cars[1].progress=1.01
	check(not bool(opportunity_row(Opportunity.observe(previous,no_close),1).get("opportunity",true)),"equal observed speed not attack")
	var changed: Dictionary=current.duplicate(true)
	var old_changed: Dictionary=previous.duplicate(true)
	changed.cars.append({"id":3,"progress":0.995})
	old_changed.cars.append({"id":3,"progress":0.99})
	check(str(opportunity_row(Opportunity.observe(old_changed,changed),1).get("reason",""))=="rival_changed_or_inactive","new closest rival does not inherit closing evidence")
	var close: Dictionary=current.duplicate(true)
	close.cars[1].progress=0.985
	check(str(opportunity_row(Opportunity.observe(previous,close),1).get("reason",""))=="too_close_or_overlap","close proximity veto")
	var stale: Dictionary=current.duplicate(true)
	stale.time=32.0
	check(not bool(Opportunity.observe(previous,stale).get("valid",true)),"stale snapshot rejected")
	var pit: Dictionary=current.duplicate(true)
	pit.cars[0]["pit_left"]=2.0
	check(opportunity_row(Opportunity.observe(previous,pit),1).is_empty(),"pit car excluded")
	var other_track: Dictionary=current.duplicate(true)
	other_track.track.code="OTHER"
	check(not bool(Opportunity.observe(previous,other_track).get("valid",true)),"track identity mismatch rejected")
	# Actual RaceEngine snapshot API: deterministic passive query, no
	# requirements for a natural attack in this short observation.
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var track: Dictionary={}
	for candidate in season.tracks:
		if str(candidate.code)=="JPN":
			track=candidate
			break
	check(not track.is_empty(),"opportunity live Suzuka payload")
	if track.is_empty(): return
	var race=RaceEngine.new(season.teams,"Ferrari",42,{},track,{})
	race.running=true
	for i in range(7): race.step(4.0)
	var prior: Dictionary=race.get_state_snapshot()
	race.step(0.2)
	var actual: Dictionary=race.get_state_snapshot()
	var rng_state: int=race.rng.state
	var live: Dictionary=race.get_racecraft_opportunities(prior)
	check(bool(live.get("valid",false)) and not bool(live.get("motion_authorized",true)),"live RaceEngine observer valid passive")
	check(var_to_bytes(actual)==var_to_bytes(race.get_state_snapshot()) and race.rng.state==rng_state,"live observer preserves sporting snapshot and RNG")
	check(var_to_bytes(live)==var_to_bytes(race.get_racecraft_opportunities(prior)),"live observer repeatable")
	print("METRIC_DYNAMIC_OPPORTUNITY_FIXTURE ",JSON.stringify({"valid":live.get("valid",false),"observed_cars":live.get("observations",[]).size(),"motion_authorized":false,"sporting_ready":false}))
	var judgement: Dictionary=race.get_racecraft_driver_judgements([prior])
	check(bool(judgement.get("valid",false)) and judgement.get("judgements",[]).size()==live.get("observations",[]).size(),"live judgement covers every observed driver")
	var distinct: Dictionary={}
	var ready: int=0
	for driver_result in judgement.get("judgements",[]):
		check(not driver_result.policy.is_empty(),"live genuine driver profile")
		if not driver_result.policy.is_empty(): distinct[str(driver_result.policy.caution)]=true
		if bool(driver_result.planning_ready): ready+=1
		check(not bool(driver_result.motion_authorized) and not bool(driver_result.sporting_ready),"live judgement passive")
	check(distinct.size()>1,"actual roster contains distinct judgement profiles")
	check(var_to_bytes(actual)==var_to_bytes(race.get_state_snapshot()) and race.rng.state==rng_state,"live judgement preserves state and RNG")
	check(var_to_bytes(judgement)==var_to_bytes(race.get_racecraft_driver_judgements([prior])),"live judgement repeatable")
	print("METRIC_INDIVIDUAL_DRIVER_LIVE ",JSON.stringify({"observed":judgement.get("judgements",[]).size(),"distinct_policies":distinct.size(),"planning_ready":ready,"motion_authorized":false,"sporting_ready":false}))
	# Raw RaceEngine callers intentionally have no longitudinal state.
	# Keep the Stage 30 legacy fixture untouched; use a separate genuine
	# 045 session for the physical comparison (not synthetic car fields).
	check(race.get_racecraft_wake_comparison(int(actual.cars[0].id),float(track.base_lap)).is_empty(),"raw engine without longitudinal state fails closed")
	var physical_race=RaceEngine.new(season.teams,"Ferrari",42,{},track,{})
	var session=WakeReplay.new()
	session.attach(physical_race,{}, {},false)
	session.recorded_simulation_revision=WakeReplay.VEHICLE_DYNAMICS_EXPERIMENTAL_SIMULATION_REVISION
	physical_race.running=true
	for i in range(7): physical_race.step(4.0)
	var physical_frame: Dictionary=physical_race.get_state_snapshot()
	var physical_rng: int=physical_race.rng.state
	var compared: int=0
	var sources: int=0
	var eligible: int=0
	for candidate in physical_frame.cars:
		if bool(candidate.get("finished",false)) or bool(candidate.get("disqualified",false)) or float(candidate.get("pit_left",0.0))>0.0 or bool(candidate.get("pit_request",false)) or float(candidate.progress)<0.0: continue
		eligible+=1
		check(candidate.has(WakeLong.KEY) and candidate.has(WakeVehicle.KEY),"045 running car has genuine physical state")
		var comparison: Dictionary=physical_race.get_racecraft_wake_comparison(int(candidate.id),float(track.base_lap))
		check(bool(comparison.get("valid",false)),"live physical wake valid for eligible car")
		if not bool(comparison.get("valid",false)): continue
		compared+=1
		if int(comparison.source_id)>=0: sources+=1
		check(not bool(comparison.motion_authorized) and not bool(comparison.legacy_pace_adjustment_applied),"live physical wake remains proposal only")
		check(var_to_bytes(comparison)==var_to_bytes(physical_race.get_racecraft_wake_comparison(int(candidate.id),float(track.base_lap))),"live wake repeatable")
	check(eligible>0 and compared==eligible,"live physical wake compares every eligible running car")
	check(var_to_bytes(physical_frame)==var_to_bytes(physical_race.get_state_snapshot()) and physical_race.rng.state==physical_rng,"live physical wake preserves state and RNG")
	print("METRIC_PHYSICAL_WAKE_LIVE ",JSON.stringify({"compared":compared,"eligible":eligible,"selected_sources":sources,"revision":session.recorded_simulation_revision,"motion_authorized":false,"sporting_ready":false}))

func slipstream_fixture() -> void:
	var defender: Dictionary={"x":18.0,"y":0.0,"tx":1.0,"ty":0.0,"speed_mps":60.0}
	var attacker: Dictionary={"x":0.0,"y":0.0,"tx":1.0,"ty":0.0,"speed_mps":60.0}
	var frozen: PackedByteArray=var_to_bytes([defender,attacker])
	var aligned: Dictionary=M.wake_sample(defender,attacker,0.0,0.0)
	check(bool(aligned.get("eligible",false)) and float(aligned.get("potential_power_w",0.0))>0.0 and float(aligned.get("drag_relief_fraction",1.0))<=0.20,"aligned straight wake potential")
	check(absf(float(aligned.potential_power_w)-0.5*1.225*60.0*60.0*60.0*float(aligned.drag_relief_fraction))<0.000001,"wake power follows drag equation")
	check(not bool(M.wake_sample(attacker,defender,0.0,0.0).get("eligible",true)),"leader cannot draft follower")
	check(not bool(M.wake_sample(defender,attacker,0.003,0.0).get("eligible",true)),"corner wake veto")
	var offset: Dictionary=attacker.duplicate()
	offset["y"]=1.1
	check(not bool(M.wake_sample(defender,offset,0.0,0.0).get("eligible",true)),"lateral wake veto")
	var far: Dictionary=attacker.duplicate()
	far["x"]=-25.0
	check(not bool(M.wake_sample(defender,far,0.0,0.0).get("eligible",true)),"distant wake veto")
	var close: Dictionary=attacker.duplicate()
	close["x"]=11.0
	check(not bool(M.wake_sample(defender,close,0.0,0.0).get("eligible",true)),"too close wake veto")
	var slow: Dictionary=attacker.duplicate()
	slow["speed_mps"]=30.0
	check(not bool(M.wake_sample(defender,slow,0.0,0.0).get("eligible",true)),"low speed wake veto")
	var turned: Dictionary=attacker.duplicate()
	turned["tx"]=0.0
	turned["ty"]=1.0
	check(not bool(M.wake_sample(defender,turned,0.0,0.0).get("eligible",true)),"heading wake veto")
	check(var_to_bytes([defender,attacker])==frozen,"wake sample immutable")
	check(var_to_bytes(aligned)==var_to_bytes(M.wake_sample(defender,attacker,0.0,0.0)),"wake sample deterministic")

func cutback_fixture() -> void:
	check(M.cutback_exit_evidence(0.5,2.0,3.0,8.0),"cutback synthetic exit gain positive control")
	check(not M.cutback_exit_evidence(0.49,2.0,3.0,8.0),"cutback insufficient gain veto")
	check(not M.cutback_exit_evidence(1.0,3.0,2.0,8.0),"cutback reversed time veto")
	check(not M.cutback_exit_evidence(1.0,2.0,9.0,8.0),"cutback horizon veto")
	var pts: Array[Vector2]=[]
	for i in range(180):
		var angle: float=TAU*float(i)/180.0
		pts.append(Vector2(cos(angle),sin(angle))*100.0)
	var loop: Dictionary=M.station_loop(pts)
	var base: Dictionary=M.lateral_candidate(loop,"center",0.0)
	var frozen: PackedByteArray=var_to_bytes([loop,base])
	var curve: Dictionary=M.cutback_curve(loop,base,0.0,1)
	var expected: Dictionary=M.switchback_curve(loop,base,-10.0,-1,true)
	var baseline: Dictionary=M.switchback_curve(loop,base,0.0,-1,true)
	check(not curve.is_empty() and not expected.is_empty() and not baseline.is_empty(),"cutback phase geometry")
	if curve.is_empty() or expected.is_empty() or baseline.is_empty(): return
	check(var_to_bytes(curve)==var_to_bytes(expected),"cutback fixed earlier phase")
	check(var_to_bytes(curve)!=var_to_bytes(baseline),"cutback candidate differs from advanced baseline")
	var joins: Dictionary=M.cubic_join_audit(curve)
	check(not joins.is_empty() and float(joins.curvature_jump_per_m)<0.00001,"cutback C2 continuity")
	check(var_to_bytes([loop,base])==frozen,"cutback immutable inputs")
	check(var_to_bytes(curve)==var_to_bytes(M.cutback_curve(loop,base,0.0,1)),"cutback deterministic geometry")
	check(M.cutback_curve(loop,base,0.0,0).is_empty(),"cutback invalid side rejected")

func switchback_reference_pair(loop: Dictionary,incumbent: Dictionary,target: float,inside: int,extended_exit: bool=false,cutback: bool=false) -> Dictionary:
	var a: Dictionary=M.switchback_curve(loop,incumbent,target,inside)
	var b: Dictionary=M.switchback_curve(loop,incumbent,target,-inside,extended_exit)
	if cutback:
		b=M.cutback_curve(loop,incumbent,target,inside)
	if a.is_empty() or b.is_empty(): return {"accepted":false,"reason":"candidate_geometry"}
	for curve in [a,b]:
		var audit: Dictionary=M.evaluate_candidate_curve(loop,curve)
		if not bool(audit.get("accepted",false)):
			return {"accepted":false,"reason":audit.get("reason","invalid_candidate")}
		if not bool(audit.resolution_ready): return {"accepted":false,"reason":"resolution"}
	var predictions: Array=[]
	for condition in ["dry","wet"]:
		var ca: Dictionary=M.timed_candidate(loop,a,condition)
		var cb: Dictionary=M.timed_candidate(loop,b,condition)
		if ca.is_empty() or cb.is_empty(): return {"accepted":false,"reason":"clock"}
		for gap in [8.0,15.0]:
			var result: Dictionary=M.switchback_prediction(ca,cb,target,inside,gap)
			if cutback:
				result=M.cutback_prediction(ca,cb,target,inside,gap)
			result["condition"]=condition
			result["initial_gap_m"]=gap
			predictions.append(result)
	return {"accepted":true,"predictions":predictions}

# Partial reports are deliberately distinct from full-matrix CI markers.
func _emit_lateral_report(kind: String, report: Dictionary) -> void:
	var shard: String=OS.get_environment("APEX_METRIC_RESEARCH_SHARD")
	if shard.begins_with("lateral_"):
		print("METRIC_SHARD_REPORT ",JSON.stringify({"shard":shard,"kind":kind,"report":report}))
	else:
		print(kind," ",JSON.stringify(report))

func _run_lateral_shard(shard: String) -> void:
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	check(not directory.is_empty(),"shard requires pinned external source directory")
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	check(manifest.tracks.size()==15,"shard manifest has exactly fifteen tracks")
	if not failures.is_empty():
		quit(1)
		return
	var index: int=int(shard.get_slice("_",1))
	var subset: Dictionary=manifest.duplicate(true)
	subset["tracks"]=manifest.tracks.slice(index*5,index*5+5)
	check(subset.tracks.size()==5,"shard has five distinct manifest rows")
	var codes: Array=[]
	for row in subset.tracks:
		check(not codes.has(row.code),"shard track unique")
		codes.append(row.code)
		check(FileAccess.file_exists(directory.path_join(str(row.file))),"shard pinned source exists "+str(row.code))
	if not failures.is_empty():
		quit(1)
		return
	print("METRIC_SHARD_BEGIN ",JSON.stringify({"shard":shard,"codes":codes}))
	var started: int=Time.get_ticks_msec()
	lateral_reference_audit(directory,subset)
	print("METRIC_SHARD_ELAPSED ",JSON.stringify({"shard":shard,"elapsed_ms":Time.get_ticks_msec()-started}))
	if failures.is_empty(): print("METRIC_RESEARCH_SHARD_PASS ",shard)
	quit(0 if failures.is_empty() else 1)

func lateral_reference_audit(directory: String, manifest: Dictionary) -> void:
	var count: int=manifest.tracks.size()
	check(count==15 or count==5,"expected full matrix or five-circuit shard")
	var reports: Array=[]
	var attempts: int=0
	var accepted: int=0
	var rejected: int=0
	var unresolved: int=0
	var selected_dry: int=0
	var selected_wet: int=0
	var dive_reports: Array=[]
	var dive_attempts: int=0
	var dive_accepted: int=0
	var dive_geometric_vetoes: int=0
	var dive_unresolved: int=0
	var dive_predictions: int=0
	var dive_safe: int=0
	var dive_safety_vetoes: int=0
	var dive_braking_pairs: int=0
	var dive_late_safe: int=0
	var dive_overlaps: int=0
	var dive_completed: int=0
	var outside_reports: Array=[]
	var outside_attempts: int=0
	var outside_accepted: int=0
	var outside_geometric_vetoes: int=0
	var outside_unresolved: int=0
	var outside_predictions: int=0
	var outside_safe: int=0
	var outside_safety_vetoes: int=0
	var outside_overlaps: int=0
	var outside_completed: int=0
	var inside_reports: Array=[]
	var inside_attempts: int=0
	var inside_accepted: int=0
	var inside_geometric_vetoes: int=0
	var inside_unresolved: int=0
	var inside_predictions: int=0
	var inside_safe: int=0
	var inside_safety_vetoes: int=0
	var inside_overlaps: int=0
	var inside_completed: int=0
	var wake_reports: Array=[]
	var wake_attempts: int=0
	var wake_accepted: int=0
	var wake_geometric_vetoes: int=0
	var wake_unresolved: int=0
	var wake_predictions: int=0
	var wake_safe: int=0
	var wake_safety_vetoes: int=0
	var wake_opportunities: int=0
	var wake_exposure_predictions: int=0
	var wake_baseline_passes: int=0
	var cutback_reports: Array=[]
	var cutback_attempts: int=0
	var cutback_accepted: int=0
	var cutback_vetoes: int=0
	var cutback_unresolved: int=0
	var cutback_predictions: int=0
	var cutback_safe: int=0
	var cutback_safety_vetoes: int=0
	var cutback_crossings: int=0
	var cutback_overlaps: int=0
	var cutback_completed: int=0
	var cutback_matched: int=0
	var cutback_gain: int=0
	var cutback_loss: int=0
	var cutback_equal: int=0
	var cutback_exit_gains: int=0
	var advanced_reports: Array=[]
	var advanced_attempts: int=0
	var advanced_accepted: int=0
	var advanced_vetoes: int=0
	var advanced_unresolved: int=0
	var advanced_predictions: int=0
	var advanced_safe: int=0
	var advanced_safety_vetoes: int=0
	var advanced_crossings: int=0
	var advanced_overlaps: int=0
	var advanced_completed: int=0
	var advanced_matched: int=0
	var advanced_gain: int=0
	var advanced_loss: int=0
	var advanced_equal: int=0
	var switch_reports: Array=[]
	var switch_attempts: int=0
	var switch_accepted: int=0
	var switch_vetoes: int=0
	var switch_unresolved: int=0
	var switch_predictions: int=0
	var switch_safe: int=0
	var switch_safety_vetoes: int=0
	var switch_crossings: int=0
	var switch_completed: int=0
	var prediction_reports: Array=[]
	var prediction_attempts: int=0
	var prediction_safe: int=0
	var prediction_vetoes: int=0
	var prediction_unresolved: int=0
	var prediction_clearances: int=0
	var defense_reports: Array=[]
	var defense_attempts: int=0
	var defense_accepted: int=0
	var defense_vetoes: int=0
	var defense_unresolved: int=0
	var multi_reports: Array=[]
	var multi_attempts: int=0
	var multi_certified: int=0
	var multi_vetoes: int=0
	var multi_unresolved: int=0
	var abort_reports: Array=[]
	var abort_attempts: int=0
	var abort_certified: int=0
	var abort_vetoes: int=0
	var abort_unresolved: int=0
	var response_reports: Array=[]
	var response_attempts: int=0
	var response_matched: int=0
	var response_vetoes: int=0
	var response_unresolved: int=0
	var response_improved: int=0
	var response_worsened: int=0
	var response_equal: int=0
	var choice_reports: Array=[]
	var choice_attempts: int=0
	var choice_completed: int=0
	var choice_vetoes: int=0
	var choice_unresolved: int=0
	var choice_selected: int=0
	var adaptive_reports: Array=[]
	var adaptive_attempts: int=0
	var adaptive_accepted: int=0
	var adaptive_vetoes: int=0
	var adaptive_unresolved: int=0
	var adaptive_usable_contexts: int=0
	var attack_reports: Array=[]
	var attack_attempts: int=0
	var attack_accepted: int=0
	var attack_vetoes: int=0
	var attack_unresolved: int=0
	var exit_reports: Array=[]
	var exit_attempts: int=0
	var exit_accepted: int=0
	var exit_width_rejected: int=0
	var exit_unresolved: int=0
	var exit_selected_dry: int=0
	var exit_selected_wet: int=0
	var phase_reports: Array=[]
	var phase_attempts: int=0
	var phase_accepted: int=0
	var phase_width_rejected: int=0
	var phase_unresolved: int=0
	var phase_selected_dry: int=0
	var phase_selected_wet: int=0
	var specs: Array=[["center","center",0.0],["left_1m","constant",1.0],["right_1m","constant",-1.0],["curvature_positive","curvature",1.5],["curvature_negative","curvature",-1.5]]
	for row in manifest.tracks:
		var code: String=str(row.code)
		var src: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(directory.path_join(str(row.file))),float(row.declared_m),"pinned TUM metric source")
		check(not src.is_empty(),"variable line source "+code)
		if src.is_empty(): continue
		var loop: Dictionary=M.station_loop(src.points_m,src.edges)
		var frozen: PackedByteArray=var_to_bytes(loop)
		var candidates: Array=[]
		for spec in specs:
			var result: Dictionary=M.evaluate_lateral_candidate(loop,str(spec[1]),float(spec[2]))
			result["id"]=spec[0]
			result["mode"]=spec[1]
			result["amplitude_m"]=spec[2]
			attempts+=1
			if bool(result.get("accepted",false)):
				accepted+=1
				if not bool(result.resolution_ready): unresolved+=1
			elif str(result.get("reason",""))=="source_tube_width":
				rejected+=1
			else:
				unresolved+=1
			candidates.append(result)
		var dry: Dictionary=M.select_lateral_candidate(candidates,"dry")
		var wet: Dictionary=M.select_lateral_candidate(candidates,"wet")
		check(not dry.is_empty() and not wet.is_empty(),"baseline remains available "+code)
		if not dry.is_empty() and str(dry.id)!="center": selected_dry+=1
		if not wet.is_empty() and str(wet.id)!="center": selected_wet+=1
		check(var_to_bytes(loop)==frozen,"lateral reference source immutable "+code)
		reports.append({"code":code,"candidates":candidates,"dry_selection":dry,"wet_selection":wet})
		var challengers: Array=[]
		for phase in [-40.0,-20.0,20.0,40.0]:
			var result: Dictionary=M.evaluate_lateral_candidate(loop,"curvature",1.5,2.0,0.5,phase)
			result["id"]="phase_"+str(phase)
			result["phase_m"]=phase
			phase_attempts+=1
			if bool(result.get("accepted",false)):
				phase_accepted+=1
				if not bool(result.resolution_ready): phase_unresolved+=1
			elif str(result.get("reason",""))=="source_tube_width":
				phase_width_rejected+=1
			else:
				phase_unresolved+=1
			challengers.append(result)
		var incumbent_dry: Dictionary={}
		var incumbent_wet: Dictionary={}
		for candidate in candidates:
			if str(candidate.id)==str(dry.get("id","")): incumbent_dry=candidate
			if str(candidate.id)==str(wet.get("id","")): incumbent_wet=candidate
		var choice_dry: Dictionary=M.select_phase_candidate(incumbent_dry,challengers,"dry")
		var choice_wet: Dictionary=M.select_phase_candidate(incumbent_wet,challengers,"wet")
		check(not choice_dry.is_empty() and not choice_wet.is_empty(),"phase search retains available incumbent "+code)
		if not choice_dry.is_empty() and str(choice_dry.id)!=str(incumbent_dry.get("id","")): phase_selected_dry+=1
		if not choice_wet.is_empty() and str(choice_wet.id)!=str(incumbent_wet.get("id","")): phase_selected_wet+=1
		check(var_to_bytes(loop)==frozen,"phase search source immutable "+code)
		phase_reports.append({"code":code,"challengers":challengers,"dry_selection":choice_dry,"wet_selection":choice_wet})
		var exit_challengers: Array=[]
		for bias in [-0.5,0.5]:
			var result: Dictionary=M.evaluate_lateral_candidate(loop,"curvature",1.5,2.0,0.5,0.0,bias)
			result["id"]="exit_"+str(bias)
			result["exit_bias"]=bias
			exit_attempts+=1
			if bool(result.get("accepted",false)):
				exit_accepted+=1
				if not bool(result.resolution_ready): exit_unresolved+=1
			elif str(result.get("reason",""))=="source_tube_width":
				exit_width_rejected+=1
			else:
				exit_unresolved+=1
			exit_challengers.append(result)
		var stage18_dry: Dictionary={}
		var stage18_wet: Dictionary={}
		for candidate in candidates+challengers:
			if str(candidate.id)==str(choice_dry.get("id","")): stage18_dry=candidate
			if str(candidate.id)==str(choice_wet.get("id","")): stage18_wet=candidate
		var exit_dry: Dictionary=M.select_phase_candidate(stage18_dry,exit_challengers,"dry")
		var exit_wet: Dictionary=M.select_phase_candidate(stage18_wet,exit_challengers,"wet")
		check(not exit_dry.is_empty() and not exit_wet.is_empty(),"exit search retains available incumbent "+code)
		if not exit_dry.is_empty() and str(exit_dry.id)!=str(stage18_dry.get("id","")): exit_selected_dry+=1
		if not exit_wet.is_empty() and str(exit_wet.id)!=str(stage18_wet.get("id","")): exit_selected_wet+=1
		check(var_to_bytes(loop)==frozen,"exit search source immutable "+code)
		exit_reports.append({"code":code,"challengers":exit_challengers,"dry_selection":exit_dry,"wet_selection":exit_wet})
		# Use the actually selected dry incumbent; reconstruct its exact
		# parameters, never assume the Stage 17 winner is universal.
		var selected: Dictionary={}
		for item in candidates+challengers+exit_challengers:
			if str(item.id)==str(exit_dry.get("id","")): selected=item
		check(not selected.is_empty(),"offensive incumbent available "+code)
		if selected.is_empty(): continue
		var mode: String=str(selected.get("mode","curvature"))
		var amplitude: float=float(selected.get("amplitude_m",1.5))
		var phase: float=float(selected.get("phase_m",0.0))
		var bias: float=float(selected.get("exit_bias",0.0))
		var incumbent: Dictionary=M.lateral_candidate(loop,mode,amplitude,30.0,phase,bias)
		check(not incumbent.is_empty(),"offensive incumbent reconstructed "+code)
		if incumbent.is_empty(): continue
		var frozen_incumbent: PackedByteArray=var_to_bytes(incumbent)
		# Fixed predeclared inputs at two independent source stations.
		# These observations are laboratory controls, not live race traces.
		var adaptive_cases: Array=[]
		for spec in [[0.17,35.0,"dry"],[0.63,65.0,"wet"]]:
			var station: float=float(loop.length_m)*float(spec[0])
			var observation: Dictionary={"opportunity":true,"sporting_ready":false,"center_gap_m":15.0,"closing_mps":2.0,"observed_speed_mps":float(spec[1])}
			var plan: Dictionary=Adaptive.plan(loop,incumbent,station,observation,str(spec[2]))
			check(bool(plan.get("valid",false)) and not bool(plan.get("motion_authorized",true)) and plan.get("arms",[]).size()==2,"adaptive complete context "+code)
			var usable: int=0
			for arm in plan.get("arms",[]):
				adaptive_attempts+=1
				if bool(arm.accepted):
					adaptive_accepted+=1
					if bool(arm.resolution_ready): usable+=1
					else: adaptive_unresolved+=1
				elif str(arm.reason) in ["source_tube_width","insufficient_projected_separation"]:
					adaptive_vetoes+=1
				else:
					adaptive_unresolved+=1
			if usable>0: adaptive_usable_contexts+=1
			adaptive_cases.append(plan)
		adaptive_reports.append({"code":code,"cases":adaptive_cases})
		# One fixed predeclared laboratory context per track, alternating
		# dry/wet by manifest order, not by success. Observation is synthetic.
		var decision_station: float=float(loop.length_m)*0.17
		var decision_history: Array=judgement_history(true)
		var decision_condition: String="dry" if code in ["AUS","CHN","ESP","GBR","HUN","ITA","UAE","BRA"] else "wet"
		for history_frame in decision_history:
			history_frame.weather.wetness_factor=0.0 if decision_condition=="dry" else 1.0
		var decision_plan: Dictionary=ManeuverChoice.plan(loop,incumbent,decision_station,decision_history,1,decision_condition)
		check(not decision_plan.is_empty() and decision_plan.get("arms",[]).size()==3,"complete common-defender candidate family "+code)
		for arm_result in decision_plan.get("arms",[]):
			choice_attempts+=1
			match str(arm_result.status):
				"completed": choice_completed+=1
				"geometric_veto","initial_mismatch","safety_veto","safe_no_completion": choice_vetoes+=1
				_: choice_unresolved+=1
		if str(decision_plan.get("decision",{}).get("choice","wait"))!="wait": choice_selected+=1
		check(not bool(decision_plan.get("decision",{}).get("motion_authorized",true)),"no sporting decision "+code)
		choice_reports.append({"code":code,"plan":decision_plan})
		# Same predeclared Stage34 laboratory contexts, fixed defender
		# profile. Do not pick new stations after seeing initial mismatch.
		var response_history: Array=decision_history.duplicate(true)
		for history_item in response_history:
			history_item.cars[1]["defense_aggression"]=65.0
		var frozen_response: PackedByteArray=var_to_bytes(response_history)
		var defense_plan: Dictionary=Defense035.plan(loop,incumbent,decision_station,response_history[-2],response_history[-1],1,decision_condition)
		response_attempts+=1
		match str(defense_plan.get("status","unresolved")):
			"matched_improved":
				response_matched+=1
				response_improved+=1
			"matched_worsened":
				response_matched+=1
				response_worsened+=1
			"matched_equal":
				response_matched+=1
				response_equal+=1
			"geometric_veto","initial_mismatch","safety_veto","baseline_veto","hold_line","no_observed_threat": response_vetoes+=1
			_: response_unresolved+=1
		check(not bool(defense_plan.get("motion_authorized",true)) and not bool(defense_plan.get("sporting_ready",true)) and bool(defense_plan.get("same_attacker",false)),"defense research only common attacker "+code)
		check(var_to_bytes(response_history)==frozen_response,"defense history immutable "+code)
		response_reports.append({"code":code,"plan":defense_plan})
		# Synthetic committed inside pulse at target-30m, not an actual
		# Stage34 selected attack (none completed there). Fixed context.
		var abort_context: Dictionary=decision_plan.get("context",{})
		check(not abort_context.is_empty(),"abort context from stage34 "+code)
		var abort_side: int=1 if float(abort_context.get("supported_curvature_per_m",0.0))>0.0 else -1
		var abort_plan: Dictionary=Abort036.plan(loop,incumbent,float(abort_context.get("target_station_m",INF)),abort_side,15.0,decision_condition)
		abort_attempts+=1
		match str(abort_plan.status):
			"abort_certified": abort_certified+=1
			"geometric_veto","continue_projected","not_behind","initial_mismatch","safety_veto","rear_not_certified","return_not_completed": abort_vetoes+=1
			_: abort_unresolved+=1
		check(not bool(abort_plan.motion_authorized) and not bool(abort_plan.sporting_ready) and bool(abort_plan.same_defender),"abort research only "+code)
		abort_reports.append({"code":code,"plan":abort_plan})
		var multi_plan: Dictionary=Multi037.plan(loop,incumbent,float(abort_context.get("target_station_m",INF)),abort_side,15.0,decision_condition)
		check(multi_plan.abort==abort_plan,"multi-car preserves stage36 result "+code)
		multi_attempts+=1
		match str(multi_plan.status):
			"roster_certified": multi_certified+=1
			"roster_veto","abort_prerequisite_veto": multi_vetoes+=1
			_: multi_unresolved+=1
		check(not bool(multi_plan.motion_authorized) and not bool(multi_plan.sporting_ready) and bool(multi_plan.same_bystander),"multi-car research only "+code)
		multi_reports.append({"code":code,"plan":multi_plan})
		check(var_to_bytes(loop)==frozen and var_to_bytes(incumbent)==frozen_incumbent,"adaptive matrix source immutable "+code)
		# Fixed deterministic target: peak supported absolute curvature.
		# No search for the easiest or widest region after seeing results.
		var target: float=0.0
		var peak: float=-1.0
		for station in loop.stations_m:
			var frame: Dictionary=M.station_frame(loop,float(station),30.0)
			if frame.is_empty(): continue
			var k: float=absf(float(frame.curvature))
			if k>peak:
				peak=k
				target=float(station)
		check(peak>=0.0,"offensive target station "+code)
		var arms: Array=[]
		for side in [-1,1]:
			var result: Dictionary=M.evaluate_offensive_candidate(loop,incumbent,target,side)
			result["side"]=side
			attack_attempts+=1
			if bool(result.get("accepted",false)):
				attack_accepted+=1
				if not bool(result.resolution_ready): attack_unresolved+=1
				result["dry_cost_s"]=float(result.levels[1].dry_s)-float(selected.levels[1].dry_s)
				result["wet_cost_s"]=float(result.levels[1].wet_s)-float(selected.levels[1].wet_s)
			elif str(result.get("reason","")) in ["source_tube_width","insufficient_projected_separation"]:
				attack_vetoes+=1
			else:
				attack_unresolved+=1
			arms.append(result)
		check(var_to_bytes(loop)==frozen and var_to_bytes(incumbent)==frozen_incumbent,"offensive search source and incumbent immutable "+code)
		attack_reports.append({"code":code,"target_station_m":target,"target_supported_curvature":peak,"incumbent_id":selected.id,"arms":arms,"sporting_ready":false})
		var target_frame: Dictionary=M.station_frame(loop,target,30.0)
		check(not target_frame.is_empty() and absf(float(target_frame.get("curvature",0.0)))>0.0000001,"defensive inside side resolved "+code)
		if target_frame.is_empty() or absf(float(target_frame.get("curvature",0.0)))<=0.0000001: continue
		var inside: int=1 if float(target_frame.curvature)>0.0 else -1
		var pairs: Array=[]
		var predictions: Array=[]
		var inside_track: Dictionary={"code":code,"target_station_m":target,"inside_side":inside,"pair_accepted":false,"predictions":[]}
		var outside_track: Dictionary={"code":code,"target_station_m":target,"inside_side":inside,"pair_accepted":false,"predictions":[]}
		var dive_track: Dictionary={"code":code,"target_station_m":target,"inside_side":inside,"pair_accepted":false,"predictions":[]}
		dive_attempts+=1
		var wake_track: Dictionary={"code":code,"target_station_m":target,"pair_accepted":false,"predictions":[]}
		wake_attempts+=1
		outside_attempts+=1
		inside_attempts+=1
		for shift in [1.0,1.375,1.75]:
			var pair: Dictionary=M.defensive_pair(loop,incumbent,target,inside,shift)
			pair["defender_shift_m"]=shift
			pair["rival_shift_m"]=2.75-shift
			defense_attempts+=1
			if bool(pair.get("accepted",false)):
				defense_accepted+=1
				if not bool(pair.resolution_ready): defense_unresolved+=1
				pair["defender_dry_cost_s"]=float(pair.defender.levels[1].dry_s)-float(selected.levels[1].dry_s)
				pair["rival_dry_cost_s"]=float(pair.rival.levels[1].dry_s)-float(selected.levels[1].dry_s)
				pair["defender_wet_cost_s"]=float(pair.defender.levels[1].wet_s)-float(selected.levels[1].wet_s)
				pair["rival_wet_cost_s"]=float(pair.rival.levels[1].wet_s)-float(selected.levels[1].wet_s)
				var defender_curve: Dictionary=M.offensive_candidate(loop,incumbent,target,inside,shift)
				var attacker_curve: Dictionary=M.offensive_candidate(loop,incumbent,target,-inside,2.75-shift)
				for condition in ["dry","wet"]:
					var defender_clock: Dictionary=M.timed_candidate(loop,defender_curve,condition)
					var attacker_clock: Dictionary=M.timed_candidate(loop,attacker_curve,condition)
					check(not defender_clock.is_empty() and not attacker_clock.is_empty(),"paired clocks available "+code)
					for gap in [8.0,15.0]:
						prediction_attempts+=1
						var prediction: Dictionary=M.predictive_duel(defender_clock,attacker_clock,target-60.0,target-60.0-gap)
						prediction["condition"]=condition
						prediction["initial_gap_m"]=gap
						prediction["defender_shift_m"]=shift
						if bool(prediction.get("accepted",false)):
							prediction_safe+=1
							check(float(prediction.minimum_margin_lower_m)>0.0,"continuous positive oriented margin "+code)
							if str(prediction.outcome)=="projected_clearance": prediction_clearances+=1
						elif str(prediction.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
							prediction_vetoes+=1
						else:
							prediction_unresolved+=1
						predictions.append(prediction)
						if shift==1.375:
							# Same audited paths and clocks; former outer attacker
							# now defends, former inner defender now attacks.
							inside_predictions+=1
							var inside_result: Dictionary=M.inside_prediction(attacker_clock,defender_clock,target,inside,target-60.0,gap)
							inside_result["condition"]=condition
							inside_result["initial_gap_m"]=gap
							if bool(inside_result.get("accepted",false)):
								inside_safe+=1
								var inside_witness: Dictionary=inside_result.get("inside_witness",{})
								check(not inside_witness.is_empty() and float(inside_result.minimum_margin_lower_m)>0.0,"inside positive interval and witness "+code)
								if bool(inside_witness.get("inside_overlap",false)): inside_overlaps+=1
								if bool(inside_witness.get("completed",false)):
									check(str(inside_result.outcome)=="projected_clearance" and bool(inside_witness.inside_overlap) and not bool(inside_witness.other_overlap),"inside completion requires witnessed overlap and body clearance "+code)
									inside_completed+=1
							elif str(inside_result.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
								inside_safety_vetoes+=1
							else:
								inside_unresolved+=1
							inside_track.predictions.append(inside_result)
							dive_predictions+=1
							var dive: Dictionary=M.divebomb_prediction(attacker_clock,defender_clock,target,inside,target-60.0,gap)
							var dive_witness: Dictionary=dive.get("divebomb_witness",{})
							var dive_base: Dictionary=dive.duplicate(true)
							dive_base.erase("divebomb_witness")
							dive_base["condition"]=condition
							dive_base["initial_gap_m"]=gap
							check(dive_base==inside_result and not dive_witness.is_empty(),"divebomb preserves stage 24 and supplies diagnostic "+code)
							dive["condition"]=condition
							dive["initial_gap_m"]=gap
							if not dive_witness.is_empty() and bool(dive_witness.defender_brake.available) and bool(dive_witness.attacker_brake.available): dive_braking_pairs+=1
							if bool(dive.get("accepted",false)):
								dive_safe+=1
								if bool(dive_witness.get("late_closing",false)): dive_late_safe+=1
								if bool(dive_witness.get("ordered_inside_overlap",false)): dive_overlaps+=1
								if bool(dive_witness.get("completed",false)):
									check(bool(dive_witness.ordered_inside_overlap) and bool(dive.inside_witness.completed),"divebomb completion requires ordered inside witness and full clearance "+code)
									dive_completed+=1
							elif str(dive.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
								dive_safety_vetoes+=1
							else:
								dive_unresolved+=1
							dive_track.predictions.append(dive)
							# Same symmetric pair, Stage 22 roles unchanged.
							outside_predictions+=1
							var outside_result: Dictionary=M.outside_prediction(defender_clock,attacker_clock,target,inside,target-60.0,gap)
							var outside_base: Dictionary=outside_result.duplicate(true)
							outside_base.erase("outside_witness")
							outside_base["condition"]=condition
							outside_base["initial_gap_m"]=gap
							outside_base["defender_shift_m"]=shift
							check(outside_base==prediction,"outside classifier preserves Stage 22 prediction "+code)
							outside_result["condition"]=condition
							outside_result["initial_gap_m"]=gap
							if bool(outside_result.get("accepted",false)):
								outside_safe+=1
								var outside_witness: Dictionary=outside_result.get("outside_witness",{})
								check(not outside_witness.is_empty() and float(outside_result.minimum_margin_lower_m)>0.0,"outside positive interval and witness "+code)
								if bool(outside_witness.get("outside_overlap",false)): outside_overlaps+=1
								if bool(outside_witness.get("completed",false)):
									check(str(outside_result.outcome)=="projected_clearance" and bool(outside_witness.outside_overlap) and not bool(outside_witness.other_overlap),"outside completion requires witnessed overlap and body clearance "+code)
									outside_completed+=1
							elif str(outside_result.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
								outside_safety_vetoes+=1
							else:
								outside_unresolved+=1
							outside_track.predictions.append(outside_result)
							wake_predictions+=1
							var wake_result: Dictionary=M.slipstream_prediction(defender_clock,attacker_clock,target-60.0,gap)
							var wake_base: Dictionary=wake_result.duplicate(true)
							wake_base.erase("slipstream")
							wake_base["condition"]=condition
							wake_base["initial_gap_m"]=gap
							wake_base["defender_shift_m"]=shift
							check(wake_base==prediction,"wake diagnostic cannot change baseline prediction "+code)
							wake_result["condition"]=condition
							wake_result["initial_gap_m"]=gap
							if bool(wake_result.get("accepted",false)):
								wake_safe+=1
								var wake: Dictionary=wake_result.get("slipstream",{})
								check(not wake.is_empty() and not bool(wake.get("physics_coupled",true)) and not bool(wake.get("completed_due_to_wake",true)),"wake no causal claim "+code)
								if not wake.is_empty():
									check(float(wake.peak_drag_relief_fraction)>=0.0 and float(wake.peak_drag_relief_fraction)<=0.20 and float(wake.potential_energy_j)>=0.0 and float(wake.sampled_exposure_s)>=0.0 and float(wake.sampled_exposure_s)<=8.000001,"bounded wake diagnostic "+code)
									if int(wake.eligible_samples)>0: wake_opportunities+=1
									if float(wake.sampled_exposure_s)>0.0: wake_exposure_predictions+=1
								if str(wake_result.outcome)=="projected_clearance": wake_baseline_passes+=1
							elif str(wake_result.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
								wake_safety_vetoes+=1
								check(not wake_result.has("slipstream"),"unsafe wake opportunity not claimed "+code)
							else:
								wake_unresolved+=1
							wake_track.predictions.append(wake_result)
			elif str(pair.get("reason","")) in ["source_tube_width","insufficient_projected_separation"]:
				defense_vetoes+=1
			else:
				defense_unresolved+=1
			if shift==1.375:
				if bool(pair.get("accepted",false)):
					inside_accepted+=1
					inside_track["pair_accepted"]=true
					outside_accepted+=1
					outside_track["pair_accepted"]=true
					wake_accepted+=1
					wake_track["pair_accepted"]=true
					dive_accepted+=1
					dive_track["pair_accepted"]=true
				elif str(pair.get("reason","")) in ["source_tube_width","insufficient_projected_separation"]:
					inside_geometric_vetoes+=1
					inside_track["reason"]=pair.reason
					outside_geometric_vetoes+=1
					outside_track["reason"]=pair.reason
					wake_geometric_vetoes+=1
					wake_track["reason"]=pair.reason
					dive_geometric_vetoes+=1
					dive_track["reason"]=pair.reason
				else:
					inside_unresolved+=1
					outside_unresolved+=1
					dive_unresolved+=1
					wake_unresolved+=1
			pairs.append(pair)
		inside_reports.append(inside_track)
		outside_reports.append(outside_track)
		wake_reports.append(wake_track)
		dive_reports.append(dive_track)
		check(var_to_bytes(loop)==frozen and var_to_bytes(incumbent)==frozen_incumbent,"defensive pair inputs immutable "+code)
		defense_reports.append({"code":code,"target_station_m":target,"inside_side":inside,"incumbent_id":selected.id,"pairs":pairs,"sporting_ready":false})
		prediction_reports.append({"code":code,"target_station_m":target,"predictions":predictions})
		var switch_result: Dictionary=switchback_reference_pair(loop,incumbent,target,inside)
		switch_attempts+=1
		if bool(switch_result.get("accepted",false)):
			switch_accepted+=1
			for prediction in switch_result.predictions:
				switch_predictions+=1
				if bool(prediction.get("accepted",false)):
					switch_safe+=1
					var witness: Dictionary=prediction.get("switchback",{})
					check(not witness.is_empty(),"switchback witness available "+code)
					if bool(witness.get("cross_behind",false)): switch_crossings+=1
					if bool(witness.get("completed",false)):
						check(str(prediction.outcome)=="projected_clearance" and bool(witness.exit_overlap) and bool(witness.cross_behind),"switchback complete requires full causal witness "+code)
						switch_completed+=1
				elif str(prediction.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
					switch_safety_vetoes+=1
				else:
					switch_unresolved+=1
		elif str(switch_result.get("reason",""))=="source_tube_width":
			switch_vetoes+=1
		else:
			switch_unresolved+=1
		check(var_to_bytes(loop)==frozen and var_to_bytes(incumbent)==frozen_incumbent,"switchback source immutable "+code)
		switch_reports.append({"code":code,"target_station_m":target,"pair":switch_result})
		var advanced: Dictionary=switchback_reference_pair(loop,incumbent,target,inside,true)
		advanced_attempts+=1
		if bool(advanced.get("accepted",false)):
			advanced_accepted+=1
			for p in advanced.predictions:
				advanced_predictions+=1
				if bool(p.get("accepted",false)):
					advanced_safe+=1
					var witness: Dictionary=p.get("switchback",{})
					check(not witness.is_empty() and float(p.minimum_margin_lower_m)>0.0,"advanced positive interval and witness "+code)
					if bool(witness.get("cross_behind",false)): advanced_crossings+=1
					if bool(witness.get("exit_overlap",false)): advanced_overlaps+=1
					if bool(witness.get("completed",false)):
						check(str(p.outcome)=="projected_clearance" and bool(witness.exit_overlap) and bool(witness.cross_behind),"advanced full causal switchback "+code)
						advanced_completed+=1
					if bool(switch_result.get("accepted",false)):
						for baseline in switch_result.predictions:
							if baseline.condition==p.condition and baseline.initial_gap_m==p.initial_gap_m and bool(baseline.get("accepted",false)):
								advanced_matched+=1
								var delta: float=float(p.final_relative_m)-float(baseline.final_relative_m)
								p["matched_final_gap_delta_m"]=delta
								if delta>0.000001: advanced_gain+=1
								elif delta< -0.000001: advanced_loss+=1
								else: advanced_equal+=1
								break
				elif str(p.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
					advanced_safety_vetoes+=1
				else:
					advanced_unresolved+=1
		elif str(advanced.get("reason",""))=="source_tube_width":
			advanced_vetoes+=1
		else:
			advanced_unresolved+=1
		check(var_to_bytes(loop)==frozen and var_to_bytes(incumbent)==frozen_incumbent,"advanced switchback source immutable "+code)
		advanced_reports.append({"code":code,"target_station_m":target,"pair":advanced})
		var cutback: Dictionary=switchback_reference_pair(loop,incumbent,target,inside,true,true)
		cutback_attempts+=1
		if bool(cutback.get("accepted",false)):
			cutback_accepted+=1
			for p in cutback.predictions:
				cutback_predictions+=1
				if bool(p.get("accepted",false)):
					cutback_safe+=1
					var witness: Dictionary=p.get("switchback",{})
					check(not witness.is_empty() and float(p.minimum_margin_lower_m)>0.0,"cutback positive interval and witness "+code)
					if bool(witness.get("cross_behind",false)): cutback_crossings+=1
					if bool(witness.get("exit_overlap",false)): cutback_overlaps+=1
					var cutback_witness: Dictionary=p.get("cutback",{})
					check(not cutback_witness.is_empty(),"cutback exit evidence available "+code)
					if bool(cutback_witness.get("exit_gain_witness",false)): cutback_exit_gains+=1
					if bool(cutback_witness.get("completed",false)):
						check(str(p.outcome)=="projected_clearance" and bool(witness.exit_overlap) and bool(witness.cross_behind) and bool(cutback_witness.exit_gain_witness),"cutback full causal switchback "+code)
						cutback_completed+=1
					if bool(advanced.get("accepted",false)):
						for baseline in advanced.predictions:
							if baseline.condition==p.condition and baseline.initial_gap_m==p.initial_gap_m and bool(baseline.get("accepted",false)):
								cutback_matched+=1
								var delta: float=float(p.final_relative_m)-float(baseline.final_relative_m)
								p["matched_final_gap_delta_m"]=delta
								if delta>0.000001: cutback_gain+=1
								elif delta< -0.000001: cutback_loss+=1
								else: cutback_equal+=1
								break
				elif str(p.get("reason","")) in ["initial_body_margin_veto","body_margin_veto","clearance_not_certified"]:
					cutback_safety_vetoes+=1
				else:
					cutback_unresolved+=1
		elif str(cutback.get("reason",""))=="source_tube_width":
			cutback_vetoes+=1
		else:
			cutback_unresolved+=1
		check(var_to_bytes(loop)==frozen and var_to_bytes(incumbent)==frozen_incumbent,"cutback switchback source immutable "+code)
		cutback_reports.append({"code":code,"target_station_m":target,"pair":cutback})
	check(reports.size()==count and attempts==count*5,"complete lateral candidate matrix")
	check(unresolved==0 and accepted+rejected==attempts,"candidate matrix no unexplained failures or unresolved convergence")
	check(phase_reports.size()==count and phase_attempts==count*4,"complete phase candidate matrix")
	check(phase_unresolved==0 and phase_accepted+phase_width_rejected==phase_attempts,"phase matrix no unexplained failures or unresolved convergence")
	check(exit_reports.size()==count and exit_attempts==count*2,"complete localized exit candidate matrix")
	check(exit_unresolved==0 and exit_accepted+exit_width_rejected==exit_attempts,"exit matrix no unexplained failures or unresolved convergence")
	check(attack_reports.size()==count and attack_attempts==count*2,"complete offensive corridor matrix")
	check(attack_unresolved==0 and attack_accepted+attack_vetoes==attack_attempts,"offensive matrix no unexplained failures or unresolved convergence")
	check(defense_reports.size()==count and defense_attempts==count*3,"complete defensive pair matrix")
	check(defense_unresolved==0 and defense_accepted+defense_vetoes==defense_attempts,"defensive matrix no unexplained failures or unresolved convergence")
	check(prediction_reports.size()==count and prediction_attempts==defense_accepted*4,"complete timed duel matrix for every accepted pair")
	check(prediction_unresolved==0 and prediction_safe+prediction_vetoes==prediction_attempts,"prediction matrix no unexplained failures")
	check(switch_reports.size()==count and switch_attempts==count,"complete switchback pair matrix")
	check(switch_unresolved==0 and switch_accepted+switch_vetoes==switch_attempts and switch_predictions==switch_accepted*4 and switch_safe+switch_safety_vetoes==switch_predictions,"switchback matrix no unexplained outcomes")
	check(inside_reports.size()==count and inside_attempts==count,"complete inside pair matrix")
	check(inside_unresolved==0 and inside_accepted+inside_geometric_vetoes==inside_attempts and inside_predictions==inside_accepted*4 and inside_safe+inside_safety_vetoes==inside_predictions,"inside matrix no unexplained outcomes")
	check(outside_reports.size()==count and outside_attempts==count,"complete outside pair matrix")
	check(outside_unresolved==0 and outside_accepted+outside_geometric_vetoes==outside_attempts and outside_predictions==outside_accepted*4 and outside_safe+outside_safety_vetoes==outside_predictions,"outside matrix no unexplained outcomes")
	check(dive_reports.size()==count and dive_attempts==count,"complete divebomb pair matrix")
	check(dive_unresolved==0 and dive_accepted+dive_geometric_vetoes==dive_attempts and dive_predictions==dive_accepted*4 and dive_safe+dive_safety_vetoes==dive_predictions,"divebomb matrix no unexplained outcomes")
	_emit_lateral_report("METRIC_DIVEBOMB_REPORT",{"count":dive_reports.size(),"attempts":dive_attempts,"accepted":dive_accepted,"geometric_vetoes":dive_geometric_vetoes,"unresolved":dive_unresolved,"predictions":dive_predictions,"interval_certified":dive_safe,"safety_vetoes":dive_safety_vetoes,"braking_pairs":dive_braking_pairs,"late_closing_certified":dive_late_safe,"ordered_inside_overlaps":dive_overlaps,"completed_projected":dive_completed,"tracks":dive_reports,"sporting_ready":false})
	_emit_lateral_report("METRIC_OUTSIDE_OVERTAKE_REPORT",{"count":outside_reports.size(),"attempts":outside_attempts,"accepted":outside_accepted,"geometric_vetoes":outside_geometric_vetoes,"unresolved":outside_unresolved,"predictions":outside_predictions,"interval_certified":outside_safe,"safety_vetoes":outside_safety_vetoes,"outside_overlap_witnesses":outside_overlaps,"completed_projected":outside_completed,"tracks":outside_reports,"sporting_ready":false})
	_emit_lateral_report("METRIC_INSIDE_OVERTAKE_REPORT",{"count":inside_reports.size(),"attempts":inside_attempts,"accepted":inside_accepted,"geometric_vetoes":inside_geometric_vetoes,"unresolved":inside_unresolved,"predictions":inside_predictions,"interval_certified":inside_safe,"safety_vetoes":inside_safety_vetoes,"inside_overlap_witnesses":inside_overlaps,"completed_projected":inside_completed,"tracks":inside_reports,"sporting_ready":false})
	check(advanced_reports.size()==count and advanced_attempts==count,"complete advanced switchback matrix")
	check(advanced_unresolved==0 and advanced_accepted+advanced_vetoes==advanced_attempts and advanced_predictions==advanced_accepted*4 and advanced_safe+advanced_safety_vetoes==advanced_predictions and advanced_matched==advanced_gain+advanced_loss+advanced_equal,"advanced matrix no unexplained outcomes")
	_emit_lateral_report("METRIC_ADVANCED_SWITCHBACK_REPORT",{"count":advanced_reports.size(),"attempts":advanced_attempts,"accepted":advanced_accepted,"width_rejected":advanced_vetoes,"unresolved":advanced_unresolved,"predictions":advanced_predictions,"interval_certified":advanced_safe,"safety_vetoes":advanced_safety_vetoes,"cross_behind_witnesses":advanced_crossings,"exit_overlap_witnesses":advanced_overlaps,"completed_projected":advanced_completed,"matched_safe":advanced_matched,"gap_improved":advanced_gain,"gap_worsened":advanced_loss,"gap_equal":advanced_equal,"tracks":advanced_reports,"sporting_ready":false})
	check(cutback_reports.size()==count and cutback_attempts==count,"complete cutback switchback matrix")
	check(cutback_unresolved==0 and cutback_accepted+cutback_vetoes==cutback_attempts and cutback_predictions==cutback_accepted*4 and cutback_safe+cutback_safety_vetoes==cutback_predictions and cutback_matched==cutback_gain+cutback_loss+cutback_equal,"cutback matrix no unexplained outcomes")
	check(wake_reports.size()==count and wake_attempts==count,"complete slipstream pair matrix")
	check(wake_unresolved==0 and wake_accepted+wake_geometric_vetoes==wake_attempts and wake_predictions==wake_accepted*4 and wake_safe+wake_safety_vetoes==wake_predictions,"slipstream matrix no unexplained outcomes")
	_emit_lateral_report("METRIC_SLIPSTREAM_REPORT",{"count":wake_reports.size(),"attempts":wake_attempts,"accepted":wake_accepted,"geometric_vetoes":wake_geometric_vetoes,"unresolved":wake_unresolved,"predictions":wake_predictions,"interval_certified":wake_safe,"safety_vetoes":wake_safety_vetoes,"wake_opportunities":wake_opportunities,"sampled_exposure_predictions":wake_exposure_predictions,"baseline_projected_clearances":wake_baseline_passes,"completed_due_to_wake":0,"physics_coupled":false,"tracks":wake_reports,"sporting_ready":false})
	_emit_lateral_report("METRIC_CUTBACK_REPORT",{"count":cutback_reports.size(),"attempts":cutback_attempts,"accepted":cutback_accepted,"width_rejected":cutback_vetoes,"unresolved":cutback_unresolved,"predictions":cutback_predictions,"interval_certified":cutback_safe,"safety_vetoes":cutback_safety_vetoes,"cross_behind_witnesses":cutback_crossings,"exit_overlap_witnesses":cutback_overlaps,"exit_gain_witnesses":cutback_exit_gains,"completed_projected":cutback_completed,"matched_safe":cutback_matched,"gap_improved":cutback_gain,"gap_worsened":cutback_loss,"gap_equal":cutback_equal,"tracks":cutback_reports,"sporting_ready":false})
	_emit_lateral_report("METRIC_SWITCHBACK_RESEARCH_REPORT",{"count":switch_reports.size(),"attempts":switch_attempts,"accepted":switch_accepted,"width_rejected":switch_vetoes,"unresolved":switch_unresolved,"predictions":switch_predictions,"interval_certified":switch_safe,"safety_vetoes":switch_safety_vetoes,"cross_behind_witnesses":switch_crossings,"completed_projected":switch_completed,"tracks":switch_reports,"sporting_ready":false})
	_emit_lateral_report("METRIC_PREDICTIVE_DUEL_REPORT",{"count":prediction_reports.size(),"attempts":prediction_attempts,"interval_certified":prediction_safe,"safety_vetoes":prediction_vetoes,"unresolved":prediction_unresolved,"projected_clearances":prediction_clearances,"tracks":prediction_reports,"approximate_arc_length_clock":true,"sporting_ready":false})
	_emit_lateral_report("METRIC_DEFENSIVE_PAIR_REPORT",{"count":defense_reports.size(),"attempts":defense_attempts,"accepted":defense_accepted,"geometric_vetoes":defense_vetoes,"unresolved":defense_unresolved,"tracks":defense_reports,"same_station_only":true,"sporting_ready":false})
	check(multi_reports.size()==count and multi_attempts==count,"complete multi-car matrix")
	check(multi_unresolved==0 and multi_certified+multi_vetoes==multi_attempts,"multi-car complete accounting")
	_emit_lateral_report("METRIC_MULTI_CAR_REPORT",{"count":multi_reports.size(),"attempts":multi_attempts,"certified":multi_certified,"not_certified":multi_vetoes,"unresolved":multi_unresolved,"tracks":multi_reports,"sporting_ready":false})
	check(abort_reports.size()==count and abort_attempts==count,"complete abort matrix")
	check(abort_unresolved==0 and abort_certified+abort_vetoes==abort_attempts,"abort complete accounting")
	_emit_lateral_report("METRIC_SAFE_ABORT_REPORT",{"count":abort_reports.size(),"attempts":abort_attempts,"certified":abort_certified,"not_certified":abort_vetoes,"unresolved":abort_unresolved,"tracks":abort_reports,"sporting_ready":false})
	check(response_reports.size()==count and response_attempts==count,"complete defense response matrix")
	check(response_unresolved==0 and response_matched+response_vetoes==response_attempts and response_matched==response_improved+response_worsened+response_equal,"defense response complete accounting")
	_emit_lateral_report("METRIC_DEFENSIVE_INTELLIGENCE_REPORT",{"count":response_reports.size(),"attempts":response_attempts,"matched":response_matched,"not_matched_or_vetoed":response_vetoes,"unresolved":response_unresolved,"improved":response_improved,"worsened":response_worsened,"equal":response_equal,"tracks":response_reports,"sporting_ready":false})
	check(choice_reports.size()==count and choice_attempts==count*3,"complete maneuver choice matrix")
	check(choice_unresolved==0 and choice_completed+choice_vetoes==choice_attempts,"maneuver choice no unexplained results")
	_emit_lateral_report("METRIC_MANEUVER_CHOICE_REPORT",{"count":choice_reports.size(),"attempts":choice_attempts,"completed":choice_completed,"not_selected_or_vetoed":choice_vetoes,"unresolved":choice_unresolved,"selected":choice_selected,"tracks":choice_reports,"sporting_ready":false})
	check(adaptive_reports.size()==count and adaptive_attempts==count*4,"complete adaptive matrix")
	check(adaptive_unresolved==0 and adaptive_accepted+adaptive_vetoes==adaptive_attempts,"adaptive no unexplained results")
	_emit_lateral_report("METRIC_ADAPTIVE_LINES_REPORT",{"count":adaptive_reports.size(),"attempts":adaptive_attempts,"accepted":adaptive_accepted,"geometric_vetoes":adaptive_vetoes,"unresolved":adaptive_unresolved,"usable_contexts":adaptive_usable_contexts,"tracks":adaptive_reports,"same_station_only":true,"sporting_ready":false})
	_emit_lateral_report("METRIC_OFFENSIVE_CORRIDOR_REPORT",{"count":attack_reports.size(),"attempts":attack_attempts,"accepted":attack_accepted,"geometric_vetoes":attack_vetoes,"unresolved":attack_unresolved,"tracks":attack_reports,"same_station_only":true,"sporting_ready":false})
	_emit_lateral_report("METRIC_EXIT_RESPONSE_REPORT",{"count":exit_reports.size(),"attempts":exit_attempts,"accepted":exit_accepted,"width_rejected":exit_width_rejected,"unresolved":exit_unresolved,"selected_dry":exit_selected_dry,"selected_reduced_grip":exit_selected_wet,"tracks":exit_reports,"sporting_ready":false})
	_emit_lateral_report("METRIC_PHASE_RESPONSE_REPORT",{"count":phase_reports.size(),"attempts":phase_attempts,"accepted":phase_accepted,"width_rejected":phase_width_rejected,"unresolved":phase_unresolved,"selected_dry":phase_selected_dry,"selected_reduced_grip":phase_selected_wet,"tracks":phase_reports,"sporting_ready":false})
	_emit_lateral_report("METRIC_LATERAL_CANDIDATE_REPORT",{"count":reports.size(),"attempts":attempts,"accepted":accepted,"width_rejected":rejected,"unresolved":unresolved,"selected_dry":selected_dry,"selected_reduced_grip":selected_wet,"tracks":reports,"quality":"finite candidate search in estimated source tube; no sporting authorization","sporting_ready":false})

func footprint_contract_fixture() -> void:
	var a: Dictionary={"x":0.0,"y":0.0,"tx":1.0,"ty":0.0}
	var b: Dictionary={"x":6.0,"y":0.0,"tx":1.0,"ty":0.0}
	var reference: Dictionary=Footprint039.laboratory_body(5.0,2.0,"existing fixed Stage22 laboratory body")
	var longer: Dictionary=Footprint039.laboratory_body(6.5,2.5,"synthetic unequal body")
	var frozen: PackedByteArray=var_to_bytes([a,b,reference,longer])
	check(absf(Footprint039.margin(a,b,reference,reference)-M.oriented_margin(a,b))<0.000001,"generalized support preserves old 5x2 instantaneous result")
	check(absf(Footprint039.margin(a,b,reference,longer)+0.25)<0.000001,"larger car vetoes previously separated pair")
	check(Footprint039.margin(a,b,reference,longer)==Footprint039.margin(b,a,longer,reference),"unequal footprint symmetry")
	var rotated: Dictionary={"x":0.0,"y":4.0,"tx":0.0,"ty":1.0}
	check(absf(Footprint039.margin(a,rotated,reference,longer)+0.75)<0.000001,"rotated long body support uses correct axis")
	var visual: Dictionary={"unit":"presentation_world_unit","length_m":5.0,"width_m":2.0,"provenance":"unscaled visual","sporting_ready":false}
	check(Footprint039.margin(a,b,visual,reference)==-INF,"presentation units cannot enter metric body certificate")
	check(Footprint039.laboratory_body(5.0,2.0,"").is_empty(),"footprint requires provenance")
	check(Footprint039.laboratory_body(INF,2.0,"synthetic").is_empty(),"nonfinite dimensions rejected")
	check(var_to_bytes([a,b,reference,longer])==frozen,"footprint comparison immutable")
	print("METRIC_FOOTPRINT_CONTRACT_FIXTURE ",JSON.stringify({"equal_body_regression":true,"unequal_body_veto":true,"visual_unit_rejected":true,"motion_authorized":false,"sporting_ready":false}))

func sporting_gate_fixture() -> void:
	var forward: Dictionary={"source_start_fraction":0.25,"reversed":false}
	var reverse: Dictionary={"source_start_fraction":0.25,"reversed":true}
	check(absf(Gate039.hypothetical_station(1.1,1000.0,forward)-1350.0)<0.000001,"hypothetical unwrapped forward station")
	check(absf(Gate039.hypothetical_station(1.1,1000.0,reverse)+850.0)<0.000001,"hypothetical reversed station")
	check(is_inf(Gate039.hypothetical_station(0.0,1000.0,{"source_start_fraction":1.0,"reversed":false})),"invalid registration phase rejected")
	check(is_inf(Gate039.hypothetical_station(INF,1000.0,forward)),"invalid registration progress rejected")
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var track: Dictionary=data.tracks[0]
	var frozen: PackedByteArray=var_to_bytes(track)
	var missing: Dictionary=Gate039.audit(track)
	check(str(missing.status)=="blocked" and missing.blockers.has("missing_metric_reference"),"missing reference cannot authorize sporting geometry")
	check(not bool(missing.motion_authorized) and not bool(missing.sporting_ready),"sporting gate fail closed")
	check(var_to_bytes(track)==frozen and missing==Gate039.audit(track),"gate immutable deterministic")

func external_geometry_fixture() -> void:
	var sample: String="# x_m,y_m,w_tr_right_m,w_tr_left_m\n0,0,4,6\n100,0,5,7\n100,100,4,6\n0,100,3,5\n"
	var p: Dictionary=M.import_metric_csv(sample,400.0,"synthetic CSV")
	check(not p.is_empty(),"metric CSV schema valid")
	if not p.is_empty():
		check(is_equal_approx(float(p.length_m),400.0),"metric source length not rescaled")
		check(M.edges_at(p.edges,0.0).is_equal_approx(Vector2(6.0,4.0)),"source asymmetric offsets preserved")
		check(M.edges_at(p.edges,50.0).is_equal_approx(Vector2(6.5,4.5)),"source edge interpolation")
		check(not bool(p.sporting_ready) and not bool(p.historical_layout_verified),"source remains research only")
	check(M.import_metric_csv(sample.replace("100,0,5,7","100,0,-5,7"),400.0,"synthetic CSV").is_empty(),"negative width rejected")
	check(M.import_metric_csv(sample.replace("100,0,5,7","0,0,5,7"),400.0,"synthetic CSV").is_empty(),"duplicate point rejected")
	check(M.import_metric_csv(sample.replace("100,0,5,7","100,0,nan,7"),400.0,"synthetic CSV").is_empty(),"invalid numeric rejected")
	check(M.import_metric_csv(sample,400.0,"").is_empty(),"missing provenance rejected")
	var directory: String=OS.get_environment("APEX_METRIC_SOURCE_DIR")
	if directory.is_empty():
		print("METRIC_EXTERNAL_SOURCE_NOT_RUN local source directory absent")
		return
	var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/research/metric_source_manifest.json"))
	var season: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var references: Dictionary=M.calendar_profiles(season.tracks)
	brazil_identity_fixture(directory,manifest,references)
	historical_calendar_fixture(directory,manifest,season)
	historical_outline_fixture(directory,manifest,references)
	cross_source_fixture(directory,manifest)
	metric_station_audit(directory,manifest)
	metric_speed_audit(directory,manifest)
	fixed_support_audit(directory,manifest)
	cubic_reference_audit(directory,manifest)
	c2_reference_audit(directory,manifest)
	cubic_speed_audit(directory,manifest)
	if OS.get_environment("APEX_METRIC_RESEARCH_SHARD")!="base":
		lateral_reference_audit(directory,manifest)
	var alignments: Array=[]
	var reports: Array=[]
	var gate_sources: Dictionary={}
	for row in manifest.tracks:
		var path: String=directory.path_join(str(row.file))
		check(FileAccess.file_exists(path),"pinned external source available "+str(row.code))
		if not FileAccess.file_exists(path): continue
		var source: Dictionary=M.import_metric_csv(FileAccess.get_file_as_string(path),float(row.declared_m),str(manifest.source)+"@"+str(manifest.commit)+"/tracks/"+str(row.file))
		check(not source.is_empty(),"metric source imported "+str(row.code))
		if source.is_empty(): continue
		check(source.points_m.size()==int(row.rows),"pinned source row count "+str(row.code))
		check(float(source.relative_length_error)<0.005,"source length matches season within research tolerance "+str(row.code))
		check(not bool(source.sporting_ready),"source not activated "+str(row.code))
		gate_sources[str(row.code)]=source
		var fit: Dictionary=M.alignment(references[str(row.code)].points_m,source.points_m)
		check(not fit.is_empty() and not bool(fit.get("sporting_ready",true)),"reference registration "+str(row.code))
		if not fit.is_empty(): alignments.append({"code":row.code,"fit":fit})
		var min_width: float=INF
		var max_width: float=0.0
		for knot in source.edges.knots:
			var width: float=float(knot.left)+float(knot.right)
			min_width=minf(min_width,width)
			max_width=maxf(max_width,width)
		reports.append({"code":row.code,"rows":source.points_m.size(),"length_m":source.length_m,"relative_error":source.relative_length_error,"min_width_m":min_width,"max_width_m":max_width,"sporting_ready":false})
	check(reports.size()==15,"all 15 pinned research profiles imported")
	check(alignments.size()==15,"all 15 reference registrations evaluated")
	var gate_reports: Array=[]
	var reference_count: int=0
	var blocked_count: int=0
	for season_track in season.tracks:
		var gate_code: String=str(season_track.code)
		var gate: Dictionary=Gate039.audit(season_track,gate_sources.get(gate_code,{}))
		check(str(gate.status)=="blocked" and not bool(gate.sporting_ready) and not bool(gate.motion_authorized),"sporting integration explicitly blocked "+gate_code)
		if str(gate.status)=="blocked": blocked_count+=1
		if bool(gate.get("has_metric_reference",false)): reference_count+=1
		check(float(gate.get("runtime_longitudinal_threshold_progress_m",0.0))>0.0,"runtime unit conversion diagnostic "+gate_code)
		gate_reports.append(gate)
	check(gate_reports.size()==20 and reference_count==15 and blocked_count==20,"all calendar gate prerequisites accounted")
	print("METRIC_SPORTING_GATE_REPORT ",JSON.stringify({"count":gate_reports.size(),"reference_count":reference_count,"blocked":blocked_count,"sporting_ready":false,"motion_authorized":false,"tracks":gate_reports}))
	print("METRIC_ALIGNMENT_REPORT ",JSON.stringify({"count":alignments.size(),"tracks":alignments,"quality":"shape comparison only, not historical certification"}))
	print("METRIC_EXTERNAL_SOURCE_REPORT ",JSON.stringify({"count":reports.size(),"tracks":reports,"missing":manifest.missing,"quality":manifest.quality}))

func run() -> void:
	var shard: String=OS.get_environment("APEX_METRIC_RESEARCH_SHARD")
	if shard in ["lateral_0","lateral_1","lateral_2"]:
		_run_lateral_shard(shard)
		return
	if shard!="" and shard!="base":
		check(false,"unknown metric research shard "+shard)
		quit(1)
		return
	footprint_contract_fixture()
	sporting_gate_fixture()
	multi_car_fixture()
	safe_abort_fixture()
	defensive_intelligence_fixture()
	maneuver_choice_fixture()
	individual_driver_fixture()
	adaptive_line_fixture()
	physical_wake_fixture()
	dynamic_opportunity_fixture()
	slipstream_fixture()
	cutback_fixture()
	advanced_switchback_fixture()
	divebomb_braking_fixture()
	switchback_witness_fixture()
	predictive_duel_fixture()
	defensive_pair_fixture()
	offensive_corridor_fixture()
	exit_response_fixture()
	phase_response_fixture()
	lateral_candidate_fixture()
	cubic_precision_fixture()
	cubic_speed_fixture()
	periodic_c2_fixture()
	cubic_geometry_fixture()
	fixed_support_fixture()
	periodic_speed_fixture()
	station_fixture()
	capacity_fraction_fixture()
	identity_fixture()
	alignment_fixture()
	external_geometry_fixture()
	corridor_fixture()
	trajectory_fixture()
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	calendar_fixture(data.tracks)
	var track: Dictionary={}
	for t in data.tracks:
		if str(t.code)=="JPN": track=t;break
	var profile: Dictionary=M.build(track,10.0,"official Suzuka range lower bound; NOT measured local width")
	check(not profile.is_empty(),"Suzuka metric profile")
	if profile.is_empty(): quit(1);return
	check(absf(float(profile.length_m)-5807.0)<0.001,"declared lap length in metres")
	var measured: float=0.0
	var pts: Array=profile.points_m
	for i in range(pts.size()): measured+=pts[i].distance_to(pts[(i+1)%pts.size()])
	check(absf(measured-5807.0)<0.02,"actual scaled centreline length")
	check(M.parallel_capacity(10.0,2.0,0.5,0.5)==3,"10m example fits three")
	check(M.parallel_capacity(12.0,2.0,0.5,0.5)==4,"12m example fits four")
	check(M.parallel_capacity(16.0,2.0,0.5,0.5)==6,"16m static packing example")
	check(M.parallel_capacity(1.0,2.0,0.5,0.5)==0,"insufficient width")
	check(M.parallel_capacity(12.0,0.0,0.5,0.5)==0,"invalid footprint")
	check(M.lane_bounds(6.0,4.0,2.0,0.5).is_equal_approx(Vector2(-2.5,4.5)),"asymmetric road boundaries")
	check(is_equal_approx(M.path_factor(0.0,2.0,0.0),1.0),"straight constant offset")
	check(is_equal_approx(M.path_factor(0.01,2.0,0.0),0.98),"inside arc shorter")
	check(is_equal_approx(M.path_factor(0.01,-2.0,0.0),1.02),"outside arc longer")
	check(M.path_factor(0.0,0.0,0.2)>1.0,"lane change has distance cost")
	check(is_inf(M.path_factor(0.5,2.0,0.0)),"singular offset rejected")
	var inside: float=M.curvature_speed_cap(M.constant_offset_curvature(0.01,2.0),20.0)
	var outside: float=M.curvature_speed_cap(M.constant_offset_curvature(0.01,-2.0),20.0)
	check(inside<outside,"shorter inside path has tighter curvature speed cap")
	check(M.curvature_speed_cap(INF,20.0)==0.0,"invalid curvature fails closed")
	print("METRIC_GEOMETRY_REPORT ",JSON.stringify({"track":"JPN","length_m":profile.length_m,"measured_polyline_m":measured,"scale":profile.scale,"quality":profile.geometry_quality,"capacity_10_12_16":[3,4,6],"inside_cap_mps":inside,"outside_cap_mps":outside}))
	if failures.is_empty():
		if shard=="base": print("METRIC_RESEARCH_SHARD_PASS base")
		else: print("METRIC_GEOMETRY_RESEARCH_PASS")
	quit(0 if failures.is_empty() else 1)
