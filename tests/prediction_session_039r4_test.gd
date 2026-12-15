extends SceneTree
const Session=preload("res://scripts/experimental/race_prediction_session_039r4.gd")
const Utility=preload("res://scripts/experimental/race_utility_session_039r3.gd")
const Multi=preload("res://scripts/experimental/race_multi_rival_039r2.gd")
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
		printerr("PREDICTION_SESSION_039R4_FAIL ",label)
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
func pair(result: Dictionary,id: int,rid: int) -> Dictionary:
	for p in result.get("predictions",[]):
		if p.car_id==id and p.rival_id==rid: return p
	return {}
func abstains(result: Dictionary,id: int,rid: int) -> bool:
	for p in result.get("abstentions",[]):
		if p.car_id==id and p.rival_id==rid: return true
	return false
func run() -> void:
	var h: Array=[frame(0),frame(5),frame(10)]
	var result: Dictionary=Session.assess_prediction(h)
	check(result.valid and not result.motion_authorized and not result.sporting_ready,"passive prediction")
	var p: Dictionary=pair(result,0,1)
	check(not p.is_empty(),"nearest pair forecast")
	check(absf(p.forecasts[1].cv_gap_m-13.0)<0.000001,"constant closing one second")
	check(absf(p.forecasts[1].cv_gap_m-p.forecasts[1].ca_gap_m)<0.000001,"constant motion agreement")
	check(pair(result,0,2).longitudinally_screened,"screen retained")
	var baseline: PackedByteArray=var_to_bytes(result)
	var reversed: Array=h.duplicate(true)
	for f in reversed: f.cars.reverse()
	check(var_to_bytes(Session.assess_prediction(reversed))==baseline,"permuted roster")
	var future: Array=h.duplicate(true)
	future.append(frame(15))
	future[3].cars[1].progress+=0.01
	check(var_to_bytes(Session.assess_prediction(future.slice(0,3)))==baseline,"future excluded from prefix")
	var interrupted: Array=h.duplicate(true)
	interrupted[1].cars[2].pit_request=true
	var interrupted_result: Dictionary=Session.assess_prediction(interrupted)
	check(abstains(interrupted_result,0,2),"interrupted pair abstains")
	check(pair(interrupted_result,0,1)==p,"other pair unaffected")
	var lapped: Array=h.duplicate(true)
	for f in lapped: f.cars[2].progress+=1.0
	check(abstains(Session.assess_prediction(lapped),0,2),"lapped rival abstains")
	var broken: Array=h.duplicate(true)
	broken[2].time=8.0
	check(not Session.assess_prediction(broken).valid,"invalid history")
	var sparse: Dictionary=Session.assess_prediction(h.slice(0,2))
	check(sparse.valid and sparse.predictions.is_empty() and not sparse.abstentions.is_empty(),"warmup abstention")
	var reports: Array=[]
	for n in [2,3,4,12,24,40]:
		for wet in [0.0,1.0]:
			var frames: Array=[frame(0,n,wet),frame(5,n,wet),frame(10,n,wet)]
			var a: Dictionary=Session.assess_prediction(frames)
			var observed: Dictionary=Multi.assess_multiple(frames)
			check(a.valid and a.predictions.size()+a.abstentions.size()==observed.pairs.size(),"pair accounting")
			var raw: PackedByteArray=var_to_bytes(a)
			var elapsed: int=0
			for i in range(4):
				var start: int=Time.get_ticks_usec()
				var repeat: Dictionary=Session.assess_prediction(frames)
				elapsed+=Time.get_ticks_usec()-start
				check(var_to_bytes(repeat)==raw,"repeat deterministic")
			reports.append({"cars":n,"wetness":wet,"predicted":a.predictions.size(),"abstained":a.abstentions.size(),"mean_usec":float(elapsed)/4.0,"output_bytes":raw.size()})
	var dense: Array=[frame(0,40),frame(5,40),frame(10,40)]
	for f in dense:
		for id in range(40): f.cars[id].progress=(100.0+1.25*float(id)+50.0*float(f.time))/1000.0
	var crowd: Dictionary=Session.assess_prediction(dense)
	check(crowd.valid and crowd.predictions.size()==780 and crowd.abstentions.is_empty(),"dense 40 all forward pairs")
	var s=FixtureSession.new()
	s.race.frame=frame(0)
	var candidate=Session.new()
	var control=Utility.new()
	check(candidate.begin(s,"epoch").ok and control.begin(s,"epoch").ok,"bind")
	check(not candidate.prediction_view().valid,"initial warmup")
	for tick in [5,10,15,20]:
		s.tick=tick
		s.race.frame=frame(tick)
		check(candidate.sample(s,"epoch").ok and control.sample(s,"epoch").ok,"sample")
		check(var_to_bytes(candidate.view())==var_to_bytes(control.view()),"memory identical")
		check(var_to_bytes(candidate.multi_view())==var_to_bytes(control.multi_view()),"perception identical")
		check(var_to_bytes(candidate.utility_view())==var_to_bytes(control.utility_view()),"utility identical")
		check(candidate.prediction_view().valid,"forecast view")
	var frozen: PackedByteArray=var_to_bytes(candidate.prediction_view())
	check(not candidate.sample(s,"epoch").ok and var_to_bytes(candidate.prediction_view())==frozen,"duplicate atomic")
	check(not candidate.sample(s,"wrong").ok and var_to_bytes(candidate.prediction_view())==frozen,"wrong epoch atomic")
	var detached: Dictionary=candidate.prediction_view()
	detached.predictions.clear()
	check(var_to_bytes(candidate.prediction_view())==frozen,"detached")
	print("PREDICTION_SESSION_039R4_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":reports,"sporting_ready":false}))
	if failures.is_empty(): print("PREDICTION_SESSION_039R4_PASS")
	quit(0 if failures.is_empty() else 1)
