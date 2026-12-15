extends SceneTree
const Session=preload("res://scripts/experimental/race_trajectory_session_039r5.gd")
const Prediction=preload("res://scripts/experimental/race_prediction_session_039r4.gd")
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
		printerr("TRAJECTORY_SESSION_039R5_FAIL ",label)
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
	var h: Array=[frame(0),frame(5),frame(10)]
	var result: Dictionary=Session.assess_trajectory(h)
	check(result.valid and not result.motion_authorized and not result.sporting_ready,"passive candidates")
	check(result.geometry_status=="blocked_unverified_metric_pose" and not result.rear_and_lateral_coverage,"explicit missing geometry")
	var d: Dictionary=driver(result,0)
	check(d.status=="diagnostic_candidates" and d.arms.size()==3,"three options")
	check(absf(d.speed_proxy_mps-60.0)<0.000001 and absf(d.accel_proxy_mps2)<0.000001,"state derived from observed progress")
	check(absf(d.arms[1].points[-1].progress_distance_m-120.0)<0.000001,"neutral progress")
	check(d.arms[0].screen.status=="veto" and d.arms[2].screen.status=="veto","wide forecast bounds veto both")
	check(d.forward_forecasts==3 and d.forward_abstentions==0,"all forward pairs accounted")
	var wet: Dictionary=driver(Session.assess_trajectory([frame(0,4,1.0),frame(5,4,1.0),frame(10,4,1.0)]),0)
	check(wet.arms[0].points[-1].progress_distance_m>d.arms[0].points[-1].progress_distance_m,"wet proxy limit changes candidate")
	var reordered: Array=h.duplicate(true)
	for f in reordered: f.cars.reverse()
	check(var_to_bytes(result)==var_to_bytes(Session.assess_trajectory(reordered)),"order invariant")
	var future: Array=h.duplicate(true)
	future.append(frame(15))
	check(var_to_bytes(result)==var_to_bytes(Session.assess_trajectory(future.slice(0,3))),"future excluded")
	var interrupted: Array=h.duplicate(true)
	interrupted[1].cars[0].pit_request=true
	check(driver(Session.assess_trajectory(interrupted),0).reason=="inactive_ego","ego interruption")
	interrupted=h.duplicate(true)
	interrupted[1].cars[2].pit_request=true
	check(driver(Session.assess_trajectory(interrupted),0).forward_abstentions==1,"rival interruption counted")
	var fast: Array=h.duplicate(true)
	fast[2].cars[0].progress+=0.02
	check(driver(Session.assess_trajectory(fast),0).reason=="initial_acceleration_outside_proxy","unmodeled acceleration abstains")
	var bad: Array=h.duplicate(true)
	bad[2].time=8.0
	check(not Session.assess_trajectory(bad).valid,"invalid history")
	var sparse: Dictionary=Session.assess_trajectory(h.slice(0,2))
	check(sparse.valid and driver(sparse,0).status=="abstain","warmup")
	var reports: Array=[]
	for n in [2,3,4,12,24,40]:
		for w in [0.0,1.0]:
			var frames: Array=[frame(0,n,w),frame(5,n,w),frame(10,n,w)]
			var a: Dictionary=Session.assess_trajectory(frames)
			check(a.valid and a.drivers.size()==n,"grid coverage")
			var raw: PackedByteArray=var_to_bytes(a)
			var elapsed: int=0
			for i in range(4):
				var start: int=Time.get_ticks_usec()
				var repeat: Dictionary=Session.assess_trajectory(frames)
				elapsed+=Time.get_ticks_usec()-start
				check(var_to_bytes(repeat)==raw,"repeat deterministic")
			reports.append({"cars":n,"wetness":w,"mean_usec":float(elapsed)/4.0,"output_bytes":raw.size()})
	var dense: Array=[frame(0,40),frame(5,40),frame(10,40)]
	for f in dense:
		for id in range(40): f.cars[id].progress=(100.0+1.25*float(id)+50.0*float(f.time))/1000.0
	var crowded: Dictionary=Session.assess_trajectory(dense)
	check(crowded.valid and crowded.drivers.size()==40,"dense grid")
	check(driver(crowded,0).forward_forecasts==39,"dense all forward forecasts")
	check(driver(crowded,0).arms[0].screen.status=="veto","dense no false pass")
	var s=FixtureSession.new()
	s.race.frame=frame(0)
	var candidate=Session.new()
	var control=Prediction.new()
	check(candidate.begin(s,"epoch").ok and control.begin(s,"epoch").ok,"bind")
	check(not candidate.trajectory_view().valid,"initial warmup")
	for tick in [5,10,15,20]:
		s.tick=tick
		s.race.frame=frame(tick)
		check(candidate.sample(s,"epoch").ok and control.sample(s,"epoch").ok,"sample")
		check(var_to_bytes(candidate.view())==var_to_bytes(control.view()),"memory identical")
		check(var_to_bytes(candidate.multi_view())==var_to_bytes(control.multi_view()),"perception identical")
		check(var_to_bytes(candidate.utility_view())==var_to_bytes(control.utility_view()),"utility identical")
		check(var_to_bytes(candidate.prediction_view())==var_to_bytes(control.prediction_view()),"prediction identical")
		check(candidate.trajectory_view().valid,"trajectory diagnostic")
	var frozen: PackedByteArray=var_to_bytes(candidate.trajectory_view())
	check(not candidate.sample(s,"epoch").ok and var_to_bytes(candidate.trajectory_view())==frozen,"duplicate atomic")
	check(not candidate.sample(s,"wrong").ok and var_to_bytes(candidate.trajectory_view())==frozen,"wrong epoch atomic")
	var detached: Dictionary=candidate.trajectory_view()
	detached.drivers.clear()
	check(var_to_bytes(candidate.trajectory_view())==frozen,"detached")
	print("TRAJECTORY_SESSION_039R5_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":reports,"sporting_ready":false}))
	if failures.is_empty(): print("TRAJECTORY_SESSION_039R5_PASS")
	quit(0 if failures.is_empty() else 1)
