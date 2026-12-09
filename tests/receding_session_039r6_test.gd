extends SceneTree
const Session=preload("res://scripts/experimental/race_receding_session_039r6.gd")
const Trajectory=preload("res://scripts/experimental/race_trajectory_session_039r5.gd")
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
		printerr("RECEDING_SESSION_039R6_FAIL ",label)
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
func driver(result: Dictionary,id: int) -> Dictionary:
	for d in result.get("drivers",[]):
		if d.car_id==id: return d
	return {}
func run() -> void:
	var reports: Array=[]
	for stride in [1,2,5]:
		for n in [2,3,4,12,24,40]:
			for wet in [0.0,1.0]:
				var s=FixtureSession.new()
				s.race.frame=frame(0,n,wet)
				var candidate=Session.new()
				var control=Trajectory.new()
				var lazy=Session.new()
				check(candidate.begin(s,"epoch",stride).ok and control.begin(s,"epoch",stride).ok and lazy.begin(s,"epoch",stride).ok,"bind")
				check(not candidate.replan_view().valid,"initial warmup")
				for k in range(1,5):
					s.tick=k*stride
					s.race.frame=frame(s.tick,n,wet)
					check(candidate.sample(s,"epoch").ok and control.sample(s,"epoch").ok and lazy.sample(s,"epoch").ok,"accepted sample")
					check(var_to_bytes(candidate.view())==var_to_bytes(control.view()),"memory parity")
					check(var_to_bytes(candidate.trajectory_view())==var_to_bytes(control.trajectory_view()),"trajectory parity")
					var start: int=Time.get_ticks_usec()
					var result: Dictionary=candidate.replan_view()
					var cold: int=Time.get_ticks_usec()-start
					check(result.valid and not result.motion_authorized and not result.sporting_ready and result.geometry_status=="blocked_unverified_metric_pose","diagnostic geometry blocked")
					if k>=3:
						var d: Dictionary=driver(result,0)
						check(d.status=="compared" and d.comparisons.size()==3,"three comparisons")
						var neutral: Dictionary=d.comparisons[1]
						check(neutral.comparable and neutral.splice_compatible,"constant neutral C2")
						check(absf(neutral.points[1].fixed_distance_from_observed_m-60.0)<0.000001 and absf(neutral.points[1].fresh_distance_from_observed_m-60.0)<0.000001,"common horizon")
						check(not d.comparisons[2].splice_compatible,"old gain not silently snapped")
					if k==4:
						var raw: PackedByteArray=var_to_bytes(result)
						check(raw==var_to_bytes(lazy.replan_view()),"read cadence independent")
						start=Time.get_ticks_usec()
						for i in range(8): check(var_to_bytes(candidate.replan_view())==raw,"cached result exact")
						var warm: float=float(Time.get_ticks_usec()-start)/8.0
						check(not candidate.sample(s,"epoch").ok and var_to_bytes(candidate.replan_view())==raw,"duplicate atomic")
						check(not candidate.sample(s,"other").ok and var_to_bytes(candidate.replan_view())==raw,"epoch atomic")
						var detached: Dictionary=candidate.replan_view()
						detached.drivers.clear()
						check(var_to_bytes(candidate.replan_view())==raw,"detached report")
						check(var_to_bytes(candidate.prediction_view())==var_to_bytes(control.prediction_view()),"prediction parity")
						check(var_to_bytes(candidate.utility_view())==var_to_bytes(control.utility_view()),"utility parity")
						check(var_to_bytes(candidate.multi_view())==var_to_bytes(control.multi_view()),"perception parity")
						reports.append({"cars":n,"wetness":wet,"stride":stride,"cold_usec":cold,"cached_read_and_serialize_usec":warm,"output_bytes":raw.size()})
	var s=FixtureSession.new()
	s.race.frame=frame(0)
	var candidate=Session.new()
	check(candidate.begin(s,"epoch").ok,"interruption bind")
	for tick in [5,10,15]:
		s.tick=tick
		s.race.frame=frame(tick)
		if tick==15: s.race.frame.cars[0].pit_request=true
		check(candidate.sample(s,"epoch").ok,"interruption sample")
	check(driver(candidate.replan_view(),0).status=="abstain","interrupted ego no comparison")
	print("RECEDING_SESSION_039R6_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":reports,"sporting_ready":false}))
	if failures.is_empty(): print("RECEDING_SESSION_039R6_PASS")
	quit(0 if failures.is_empty() else 1)
