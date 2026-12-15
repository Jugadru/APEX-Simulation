extends SceneTree
const Session=preload("res://scripts/experimental/race_adaptive_defense_session_039r7.gd")
const Receding=preload("res://scripts/experimental/race_receding_session_039r6.gd")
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
		printerr("ADAPTIVE_DEFENSE_SESSION_039R7_FAIL ",label)
func car(id: int,progress: float) -> Dictionary:
	return {"id":id,"progress":progress,"pit_request":false,"risk_tolerance":100.0,"skill":100.0,"spatial_awareness":100.0,"wear":0.0,"driver_soul":{"version":"3.0","initiative":1.0,"confidence":1.0,"pressure":0.0,"focus":1.0}}
func frame(tick: int,n: int=4,wet: float=0.0) -> Dictionary:
	var t: float=float(tick)*0.2
	# Cars 0 and 2 pursue defender 1. Car 0 screens car 2.
	var cars: Array=[car(0,(100.0+60.0*t)/1000.0),car(1,(132.0+56.0*t)/1000.0)]
	if n>=3: cars.append(car(2,(94.0+59.0*t)/1000.0))
	if n>=4: cars.append(car(3,(155.0+49.0*t)/1000.0))
	for id in range(4,n): cars.append(car(id,(200.0+18.0*float(id-4)+54.0*t)/1000.0))
	return {"time":t,"track":{"code":"LAB","lap_km":1.0},"profile":"fixture","running":true,"finished":false,"cars":cars,"weather":{"wetness_factor":wet}}
func driver(result: Dictionary,id: int) -> Dictionary:
	for d in result.get("drivers",[]):
		if d.car_id==id: return d
	return {}
func run() -> void:
	var history: Array=[frame(0,3),frame(1,3),frame(2,3)]
	var view: Dictionary=Session.assess_defense(history)
	var d: Dictionary=driver(view,1)
	check(view.valid and not view.motion_authorized and not view.sporting_ready and not view.lateral_coverage,"passive rear view")
	check(d.nearest_id==0 and d.threats.size()==2,"two rear pursuers")
	check(d.intent=="consider_early_defense","low caution early intent")
	check(d.threats[0].forecast_available and d.threats[0].evidence_s>=0.4-0.000001,"causal evidence")
	check(d.threats[1].screened and d.threats[1].decision.intent!="consider_early_defense","farther pursuer not selected")
	var cautious: Array=history.duplicate(true)
	for f in cautious:
		f.weather.wetness_factor=1.0
		f.cars[1].wear=100.0
		f.cars[1].risk_tolerance=0.0
		f.cars[1].skill=0.0
		f.cars[1].spatial_awareness=0.0
		f.cars[1].driver_soul={"version":"3.0","initiative":0.0,"confidence":0.0,"pressure":1.0,"focus":0.0}
	check(driver(Session.assess_defense(cautious),1).intent=="monitor","same geometry cautious defender")
	var interrupted: Array=history.duplicate(true)
	interrupted[1].cars[0].pit_request=true
	var miss: Dictionary=driver(Session.assess_defense(interrupted),1)
	check(miss.nearest_id==0 and not miss.threats[0].forecast_available and miss.intent=="monitor","newly active nearest remains present")
	check(miss.threats[1].forecast_available and miss.threats[1].screened,"other history independent")
	var tied: Array=history.duplicate(true)
	for f in tied: f.cars[2].progress=f.cars[0].progress
	var tie: Dictionary=driver(Session.assess_defense(tied),1)
	check(tie.nearest_id==0 and tie.threats[0].screened and tie.threats[1].screened and tie.intent!="consider_early_defense","ties conservatively screened")
	var lapped: Array=history.duplicate(true)
	for f in lapped: f.cars[0].progress+=1.0
	var lap: Dictionary=driver(Session.assess_defense(lapped),1)
	check(lap.nearest_id==0 and not lap.threats[0].position_target and lap.intent!="consider_early_defense","lapped not position target")
	var late: Array=history.duplicate(true)
	for f in late: f.cars[0].progress=float(f.cars[1].progress)-0.008
	check(driver(Session.assess_defense(late),1).intent=="hold_line","late approach hold")
	var rev: Array=history.duplicate(true)
	for f in rev: f.cars.reverse()
	check(var_to_bytes(view)==var_to_bytes(Session.assess_defense(rev)),"roster order independent")
	var future: Array=history.duplicate(true)
	future.append(frame(3,3))
	check(var_to_bytes(view)==var_to_bytes(Session.assess_defense(future.slice(0,3))),"future excluded")
	var bad: Array=history.duplicate(true)
	bad[2].time=8.0
	check(not Session.assess_defense(bad).valid,"invalid interval")
	check(driver(view,2).reason=="no_observed_rear_pair","absence is unknown")
	var inactive: Array=history.duplicate(true)
	inactive[2].cars[1].pit_request=true
	check(driver(Session.assess_defense(inactive),1).reason=="inactive_defender","inactive defender")
	var dense: Array=[frame(0,40),frame(1,40),frame(2,40)]
	for f in dense:
		for id in range(40): f.cars[id].progress=(100.0+1.25*float(id)+50.0*float(f.time))/1000.0
	var crowd: Dictionary=Session.assess_defense(dense)
	var total: int=0
	for dd in crowd.drivers:
		total+=dd.threats.size()
		check(dd.intent!="consider_early_defense","dense equal-speed no early defense")
	check(crowd.valid and total==780,"dense all rear pairs")
	var reports: Array=[]
	for stride in [1,2,5]:
		for n in [2,3,4,12,24,40]:
			for wet in [0.0,1.0]:
				var s=FixtureSession.new()
				s.race.frame=frame(0,n,wet)
				var candidate=Session.new()
				var old=Receding.new()
				check(not candidate.defense_view().valid,"prebind warmup")
				check(candidate.begin(s,"epoch",stride).ok and old.begin(s,"epoch",stride).ok,"bind")
				check(not candidate.defense_view().valid and candidate.defense_view().epoch=="epoch" and candidate.defense_view().last_tick==0,"initial cache rebound")
				for k in range(1,5):
					s.tick=k*stride
					s.race.frame=frame(s.tick,n,wet)
					check(candidate.sample(s,"epoch").ok and old.sample(s,"epoch").ok,"sample")
					check(var_to_bytes(candidate.view())==var_to_bytes(old.view()),"memory parity")
				var start: int=Time.get_ticks_usec()
				var result: Dictionary=candidate.defense_view()
				var cold: int=Time.get_ticks_usec()-start
				check(result.valid and result.drivers.size()==n,"all drivers")
				for dd in result.drivers:
					var count: int=0
					for t in dd.threats:
						if t.decision.intent=="consider_early_defense": count+=1
					check(count<=1,"at most one early intent")
				var raw: PackedByteArray=var_to_bytes(result)
				start=Time.get_ticks_usec()
				for i in range(8): check(var_to_bytes(candidate.defense_view())==raw,"cached deterministic")
				var warm: float=float(Time.get_ticks_usec()-start)/8.0
				check(not candidate.sample(s,"epoch").ok and var_to_bytes(candidate.defense_view())==raw,"duplicate atomic")
				check(not candidate.sample(s,"wrong").ok and var_to_bytes(candidate.defense_view())==raw,"epoch atomic")
				var detached: Dictionary=candidate.defense_view()
				detached.drivers.clear()
				check(var_to_bytes(candidate.defense_view())==raw,"detached")
				check(var_to_bytes(candidate.replan_view())==var_to_bytes(old.replan_view()),"replan parity")
				check(var_to_bytes(candidate.utility_view())==var_to_bytes(old.utility_view()),"utility parity")
				reports.append({"cars":n,"wetness":wet,"stride":stride,"cold_usec":cold,"cached_read_and_serialize_usec":warm,"output_bytes":raw.size()})
	print("ADAPTIVE_DEFENSE_SESSION_039R7_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":reports,"sporting_ready":false}))
	if failures.is_empty(): print("ADAPTIVE_DEFENSE_SESSION_039R7_PASS")
	quit(0 if failures.is_empty() else 1)
