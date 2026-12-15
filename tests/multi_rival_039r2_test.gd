extends SceneTree
const Multi=preload("res://scripts/experimental/race_multi_rival_039r2.gd")
const Memory=preload("res://scripts/experimental/race_battle_memory_039r1.gd")
const Legacy=preload("res://scripts/experimental/race_driver_judgement_033.gd")
class FixtureRace extends RefCounted:
	var frame: Dictionary={}
	func get_state_snapshot() -> Dictionary: return frame
class FixtureSession extends RefCounted:
	var race=FixtureRace.new()
	var tick: int=0
	var recorded_simulation_revision: String="fixture"
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("MULTI_RIVAL_039R2_FAIL ",label)
func car(id: int,progress: float) -> Dictionary:
	return {"id":id,"progress":progress,"pit_request":false,"risk_tolerance":100.0,"skill":100.0,"spatial_awareness":100.0,"wear":0.0,"driver_soul":{"version":"3.0","initiative":1.0,"confidence":1.0,"pressure":0.0,"focus":1.0}}
func frame(tick: int,n: int=4,wet: float=0.0) -> Dictionary:
	var t: float=float(tick)*0.2
	# Actor 0 closes on cars 1, 2, 3 independently. Car 1 screens car 2.
	var cars: Array=[car(0,(100.0+60.0*t)/1000.0),car(1,(125.0+56.0*t)/1000.0)]
	if n>=3: cars.append(car(2,(145.0+50.0*t)/1000.0))
	if n>=4: cars.append(car(3,(155.0+49.0*t)/1000.0))
	for id in range(4,n): cars.append(car(id,(200.0+18.0*float(id-4)+54.0*t)/1000.0))
	return {"time":t,"track":{"code":"LAB","lap_km":1.0},"profile":"fixture","running":true,"finished":false,"cars":cars,"weather":{"wetness_factor":wet}}
func pair(result: Dictionary,actor: int,rival: int) -> Dictionary:
	for row in result.get("pairs",[]):
		if row.car_id==actor and row.rival_id==rival: return row
	return {}
func baseline_subset(result: Dictionary) -> bool:
	for row in result.baseline:
		if row.planning_ready:
			var p: Dictionary=pair(result,row.car_id,row.rival_id)
			if not bool(p.get("planning_ready",false)) or float(p.get("evidence_s",0.0))+0.000000001<float(row.evidence_s): return false
	return true
func run() -> void:
	var history: Array=[frame(0),frame(5),frame(10)]
	var result: Dictionary=Multi.assess_multiple(history)
	check(result.valid,"valid history")
	check(result.baseline==Legacy.assess(history).judgements,"exact original baseline")
	check(baseline_subset(result),"all original positive pairs retained")
	check(pair(result,0,1).get("planning_ready",false),"nearest ready")
	check(pair(result,0,2).get("planning_ready",false),"second ready")
	check(pair(result,0,3).get("planning_ready",false),"third ready")
	check(pair(result,0,1).get("intervening_ids",[])==[],"nearest unscreened")
	check(pair(result,0,2).get("intervening_ids",[])==[1],"second screened")
	check(pair(result,0,3).get("intervening_ids",[])==[1,2],"third screened")
	check(not pair(result,0,2).get("unscreened_ready",true),"no screened recommendation")
	check(not result.motion_authorized and not result.sporting_ready,"no authorization")
	var reversed: Array=history.duplicate(true)
	for f in reversed: f.cars.reverse()
	check(var_to_bytes(result)==var_to_bytes(Multi.assess_multiple(reversed)),"permutation invariant")
	var changed: Array=history.duplicate(true)
	changed[1].cars[2].pit_request=true
	var veto: Dictionary=Multi.assess_multiple(changed)
	check(not pair(veto,0,2).get("planning_ready",true),"interrupted pair gets no credit")
	check(pair(veto,0,1).get("planning_ready",false),"other pair unaffected")
	changed=history.duplicate(true)
	changed[0].cars[2].pit_request=true
	veto=Multi.assess_multiple(changed)
	check(absf(float(pair(veto,0,2).get("evidence_s",-1.0))-1.0)<0.000001,"no cross-gap evidence")
	check(absf(float(pair(veto,0,1).get("evidence_s",-1.0))-2.0)<0.000001,"other pair full evidence")
	changed=history.duplicate(true)
	for f in changed:
		f.cars[2].progress=f.cars[1].progress
	veto=Multi.assess_multiple(changed)
	check(pair(veto,0,1).get("intervening_ids",[])==[2] and pair(veto,0,2).get("intervening_ids",[])==[1],"ties conservatively screened")
	changed=history.duplicate(true)
	for f in changed:
		f.cars[2].progress+=1.0
	veto=Multi.assess_multiple(changed)
	check(not pair(veto,0,2).get("opportunity",true),"lapped physical target veto")
	changed=history.duplicate(true)
	changed[1].cars[0].progress=0.15
	changed[2].cars[0].progress=0.15
	changed[2].cars[1].progress=changed[1].cars[1].progress-0.01
	veto=Multi.assess_multiple(changed)
	check(not pair(veto,0,1).get("opportunity",true),"reverse motion veto")
	changed=history.duplicate(true)
	changed[2].cars[1].id=0
	check(not Multi.assess_multiple(changed).valid,"duplicate ID rejected")
	changed=history.duplicate(true)
	changed[2].time=8.0
	check(not Multi.assess_multiple(changed).valid,"time gap rejected")
	changed=history.duplicate(true)
	changed[2].track.code="OTHER"
	check(not Multi.assess_multiple(changed).valid,"track mismatch rejected")
	check(not Multi.assess_multiple([frame(0),frame(5,3)]).valid,"roster mismatch rejected")
	changed=history.duplicate(true)
	for f in changed:
		f.cars[0].wear=100.0
		f.weather.wetness_factor=1.0
	veto=Multi.assess_multiple(changed)
	check(float(pair(veto,0,1).policy.required_evidence_s)>float(pair(result,0,1).policy.required_evidence_s),"worn tyres and wet policy")
	changed=history.duplicate(true)
	for f in changed:
		f.cars[1].progress=float(f.cars[0].progress)+0.02
	veto=Multi.assess_multiple(changed)
	check(not pair(veto,0,1).get("opportunity",true),"equal speeds veto")
	check(pair(veto,0,2).get("planning_ready",false),"slower screened rival still observed")
	var grid_reports: Array=[]
	for n in [2,3,4,12,24,40]:
		for wet in [0.0,1.0]:
			var frames: Array=[frame(0,n,wet),frame(5,n,wet),frame(10,n,wet)]
			var a: Dictionary=Multi.assess_multiple(frames)
			check(a.valid and baseline_subset(a),"baseline subset grid %d wet %s"%[n,wet])
			check(a.pairs.size()<=n*(n-1),"bounded pairs")
			var raw: PackedByteArray=var_to_bytes(a)
			var multi_usec: int=0
			var baseline_usec: int=0
			var baseline_raw: PackedByteArray=var_to_bytes(Legacy.assess(frames))
			for i in range(8):
				var start: int=Time.get_ticks_usec()
				var baseline_result: Dictionary=Legacy.assess(frames)
				baseline_usec+=Time.get_ticks_usec()-start
				start=Time.get_ticks_usec()
				var candidate_result: Dictionary=Multi.assess_multiple(frames)
				multi_usec+=Time.get_ticks_usec()-start
				check(var_to_bytes(candidate_result)==raw and var_to_bytes(baseline_result)==baseline_raw,"deterministic repeat")
			grid_reports.append({"cars":n,"wetness":wet,"pairs":a.pairs.size(),"baseline_mean_usec":float(baseline_usec)/8.0,"multi_mean_usec":float(multi_usec)/8.0,"baseline_output_bytes":baseline_raw.size(),"multi_output_bytes":raw.size()})
	var dense: Array=[frame(0,40),frame(5,40),frame(10,40)]
	for f in dense:
		for id in range(40): f.cars[id].progress=(100.0+1.25*float(id)+50.0*float(f.time))/1000.0
	var crowded: Dictionary=Multi.assess_multiple(dense)
	check(crowded.valid and crowded.pairs.size()==780,"dense 40-car forward pairs")
	check(pair(crowded,0,39).intervening_ids.size()==38,"dense screening list")
	check(not pair(crowded,0,1).opportunity,"sub-minimum gap veto")
	check(not Multi.assess_multiple([frame(0,41),frame(5,41)]).valid,"grid cap")
	var s=FixtureSession.new()
	s.race.frame=frame(0)
	var m=Multi.new()
	var legacy=Memory.new()
	check(m.begin(s,"epoch").ok and legacy.begin(s,"epoch").ok,"same session")
	for tick in [5,10,15,20]:
		s.tick=tick
		s.race.frame=frame(tick)
		check(m.sample(s,"epoch").ok and legacy.sample(s,"epoch").ok,"accepted sample")
		check(var_to_bytes(m.view())==var_to_bytes(legacy.view()),"inherited memory unchanged")
		check(m.multi_view().valid,"session pair view")
	var frozen: PackedByteArray=var_to_bytes(m.multi_view())
	check(not m.sample(s,"epoch").ok and var_to_bytes(m.multi_view())==frozen,"duplicate atomic")
	var external: Dictionary=m.multi_view()
	external.pairs.clear()
	check(var_to_bytes(m.multi_view())==frozen,"detached view")
	print("MULTI_RIVAL_039R2_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":grid_reports,"sporting_ready":false}))
	if failures.is_empty(): print("MULTI_RIVAL_039R2_PASS")
	quit(0 if failures.is_empty() else 1)
