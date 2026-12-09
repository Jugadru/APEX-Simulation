extends SceneTree
const Multi=preload("res://scripts/experimental/race_multi_rival_039r2.gd")
const Session=preload("res://scripts/experimental/race_utility_session_039r3.gd")
const Policy=preload("res://scripts/experimental/race_utility_policy_039r3.gd")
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
		printerr("UTILITY_SESSION_039R3_FAIL ",label)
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
func decision(result: Dictionary,id: int) -> Dictionary:
	for d in result.get("decisions",[]):
		if d.car_id==id: return d
	return {}
func option(d: Dictionary,rival: int) -> Dictionary:
	for o in d.get("options",[]):
		if o.rival_id==rival: return o
	return {}
func run() -> void:
	var history: Array=[frame(0),frame(5),frame(10)]
	var result: Dictionary=Session.assess_utility(history)
	var d: Dictionary=decision(result,0)
	check(result.valid and not result.motion_authorized and not result.sporting_ready,"valid passive assessment")
	check(d.selected_rival==1 and d.baseline_rival==1,"nearest candidate selected")
	check(option(d,1).score_milli==706,"pinned fixture score")
	check(not option(d,2).eligible and option(d,2).reason=="longitudinal_screen","second rival screened")
	check(not option(d,3).eligible and option(d,3).reason=="longitudinal_screen","third rival screened")
	var wet_worn: Array=history.duplicate(true)
	for f in wet_worn:
		f.weather.wetness_factor=1.0
		f.cars[0].wear=100.0
		f.cars[0].risk_tolerance=0.0
		f.cars[0].skill=0.0
		f.cars[0].spatial_awareness=0.0
		f.cars[0].driver_soul={"version":"3.0","initiative":0.0,"confidence":0.0,"pressure":1.0,"focus":0.0}
	var careful: Dictionary=decision(Session.assess_utility(wet_worn),0)
	check(careful.baseline_rival==1 and careful.intent=="hold","same opportunity cautious driver holds")
	check(option(careful,1).score_milli==144,"pinned caution utility")
	var blocked: Array=history.duplicate(true)
	for f in blocked: f.cars[1].progress=float(f.cars[0].progress)+0.02
	var wait: Dictionary=decision(Session.assess_utility(blocked),0)
	check(wait.intent=="hold" and wait.selected_rival==-1,"no attack through intermediate car")
	check(option(wait,2).reason=="longitudinal_screen","screen retained")
	var reversed: Array=history.duplicate(true)
	for f in reversed: f.cars.reverse()
	check(var_to_bytes(result)==var_to_bytes(Session.assess_utility(reversed)),"roster permutation")
	var broken: Array=history.duplicate(true)
	broken[2].time=8.0
	check(not Session.assess_utility(broken).valid,"invalid history rejected")
	var reports: Array=[]
	for n in [2,3,4,12,24,40]:
		for wet in [0.0,1.0]:
			var frames: Array=[frame(0,n,wet),frame(5,n,wet),frame(10,n,wet)]
			var observed: Dictionary=Multi.assess_multiple(frames)
			var assessed: Dictionary=Session.assess_utility(frames)
			check(assessed.valid and assessed.decisions.size()==n,"grid decision coverage")
			check(var_to_bytes(assessed)==var_to_bytes(Policy.evaluate(observed)),"exact observation adapter")
			var raw: PackedByteArray=var_to_bytes(assessed)
			var elapsed: int=0
			for i in range(8):
				var start: int=Time.get_ticks_usec()
				var repeated: Dictionary=Policy.evaluate(observed)
				elapsed+=Time.get_ticks_usec()-start
				check(var_to_bytes(repeated)==raw,"deterministic policy")
			reports.append({"cars":n,"wetness":wet,"pairs":observed.pairs.size(),"policy_mean_usec":float(elapsed)/8.0,"output_bytes":raw.size()})
	var dense: Array=[frame(0,40),frame(5,40),frame(10,40)]
	for f in dense:
		for id in range(40): f.cars[id].progress=(100.0+1.25*float(id)+50.0*float(f.time))/1000.0
	var crowd: Dictionary=Session.assess_utility(dense)
	check(crowd.valid and crowd.decisions.size()==40,"dense grid evaluated")
	for dd in crowd.decisions: check(dd.selected_rival==-1,"dense equal speeds hold")
	var s=FixtureSession.new()
	s.race.frame=frame(0)
	var candidate=Session.new()
	var control=Multi.new()
	check(candidate.begin(s,"epoch").ok and control.begin(s,"epoch").ok,"bind both")
	check(not candidate.utility_view().valid,"no evidence at start")
	for tick in [5,10,15,20]:
		s.tick=tick
		s.race.frame=frame(tick)
		check(candidate.sample(s,"epoch").ok and control.sample(s,"epoch").ok,"accepted sample")
		check(var_to_bytes(candidate.view())==var_to_bytes(control.view()),"inherited memory identical")
		check(var_to_bytes(candidate.multi_view())==var_to_bytes(control.multi_view()),"inherited perception identical")
		check(candidate.utility_view().valid,"utility view available")
	var frozen: PackedByteArray=var_to_bytes(candidate.utility_view())
	check(not candidate.sample(s,"epoch").ok and var_to_bytes(candidate.utility_view())==frozen,"duplicate rejected atomically")
	check(not candidate.sample(s,"other").ok and var_to_bytes(candidate.utility_view())==frozen,"wrong epoch rejected")
	var detached: Dictionary=candidate.utility_view()
	detached.decisions.clear()
	check(var_to_bytes(candidate.utility_view())==frozen,"detached output")
	print("UTILITY_SESSION_039R3_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":reports,"sporting_ready":false}))
	if failures.is_empty(): print("UTILITY_SESSION_039R3_PASS")
	quit(0 if failures.is_empty() else 1)
