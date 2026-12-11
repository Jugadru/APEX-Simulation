extends SceneTree
const Memory=preload("res://scripts/experimental/race_battle_memory_039r1.gd")
class FixtureRace extends RefCounted:
	var frame: Dictionary={}
	func get_state_snapshot() -> Dictionary: return frame
class FixtureSession extends RefCounted:
	var race=FixtureRace.new()
	var tick: int=0
	var recorded_simulation_revision: String="fixture"
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("BATTLE_MEMORY_039R1_FAIL ",label)
func car(id: int, progress: float, pit: bool) -> Dictionary:
	return {"id":id,"progress":progress,"pit_request":pit,"risk_tolerance":100.0,"skill":100.0,"spatial_awareness":100.0,"wear":0.0,"driver_soul":{"version":"3.0","initiative":1.0,"confidence":1.0,"pressure":0.0,"focus":1.0}}
func frame(tick: int, pit: bool=false, reverse: bool=false) -> Dictionary:
	var t: float=float(tick)*0.2
	var cars: Array=[car(0,(100.0+50.0*t)/1000.0,false),car(1,(123.0+48.0*t)/1000.0,pit),car(2,(145.0+45.0*t)/1000.0,false)]
	if reverse: cars.reverse()
	return {"time":t,"track":{"code":"LAB","lap_km":1.0},"profile":"fixture","running":true,"finished":false,"cars":cars,"weather":{"wetness_factor":0.0}}
func driver(m, id: int) -> Dictionary: return m.view().drivers[id]
func feed(m, s, tick: int, pit: bool=false, reverse: bool=false) -> Dictionary:
	s.tick=tick
	s.race.frame=frame(tick,pit,reverse)
	return m.sample(s,"epoch-1")
func run() -> void:
	var m=Memory.new()
	var s=FixtureSession.new()
	s.race.frame=frame(0)
	check(m.begin(s,"epoch-1").ok,"bind")
	check(not m.begin(s,"epoch-1").ok,"no implicit reset")
	check(not m.sample(s,"epoch-1").ok,"duplicate initial")
	check(feed(m,s,5).ok,"first interval")
	var d: Dictionary=driver(m,0)
	check(d.started==1 and d.active.rival==1 and d.active.start_tick==5,"one episode starts")
	var frozen: PackedByteArray=var_to_bytes(m.view())
	check(not m.sample(s,"epoch-1").ok and var_to_bytes(m.view())==frozen,"duplicate atomic")
	var other=FixtureSession.new()
	other.tick=10
	other.race.frame=frame(10)
	check(not m.sample(other,"epoch-1").ok and var_to_bytes(m.view())==frozen,"cross-session same key rejected")
	s.tick=10
	s.race.frame=frame(10)
	check(not m.sample(s,"epoch-2").ok and var_to_bytes(m.view())==frozen,"wrong epoch rejected")
	s.race.frame.time=2.1
	check(not m.sample(s,"epoch-1").ok and var_to_bytes(m.view())==frozen,"clock mismatch atomic")
	s.race.frame=frame(10)
	s.race.frame.cars[1].id=0
	check(not m.sample(s,"epoch-1").ok and var_to_bytes(m.view())==frozen,"duplicate roster rejected")
	s.race.frame=frame(10)
	s.race.frame.cars.pop_back()
	check(not m.sample(s,"epoch-1").ok and var_to_bytes(m.view())==frozen,"roster change rejected")
	check(feed(m,s,10).ok,"resume valid next sample")
	d=driver(m,0)
	check(d.started==1 and d.active.serial==1 and d.active.last_tick==10,"same episode retained")
	frozen=var_to_bytes(m.view())
	check(not feed(m,s,20).ok and var_to_bytes(m.view())==frozen,"gap rejected")
	check(not feed(m,s,5).ok and var_to_bytes(m.view())==frozen,"rewind rejected")
	check(feed(m,s,15,true).ok,"rival pits")
	d=driver(m,0)
	check(d.closed==1 and d.active.is_empty() and d.last_closed.rival==1,"close previous rival")
	check(feed(m,s,20,true).ok,"new rival evidence")
	d=driver(m,0)
	check(d.started==2 and d.active.rival==2 and d.rivals[1].closed==1 and d.rivals[2].started==1,"independent rival memory")
	check(feed(m,s,25,true).ok and m.view().history_size==3,"bounded history")
	frozen=var_to_bytes(m.view())
	s.recorded_simulation_revision="changed"
	check(not m.sample(s,"epoch-1").ok and var_to_bytes(m.view())==frozen,"revision changed")
	s.recorded_simulation_revision="fixture"
	frozen=var_to_bytes(m.view())
	var external: Dictionary=m.view()
	external.drivers[0].started=999
	check(var_to_bytes(m.view())==frozen,"output detached")
	var replay=Memory.new()
	var replay_session=FixtureSession.new()
	replay_session.race.frame=frame(0,false,true)
	check(replay.begin(replay_session,"epoch-1").ok,"independent replay bind")
	for tick in [5,10,15,20,25]:
		check(feed(replay,replay_session,tick,tick>=15,true).ok,"ordered replay sample")
	check(var_to_bytes(replay.view())==frozen,"exact replay and roster permutation")
	var replacement=FixtureRace.new()
	replacement.frame=frame(30,true)
	s.race=replacement
	s.tick=30
	check(not m.sample(s,"epoch-1").ok and var_to_bytes(m.view())==frozen,"engine restore rejected")
	var reset=Memory.new()
	check(reset.begin(s,"epoch-2").ok and driver(reset,0).started==0,"new epoch clean")
	for stride in [1,2,5]:
		var rate=Memory.new()
		var rate_session=FixtureSession.new()
		rate_session.race.frame=frame(0)
		check(rate.begin(rate_session,"epoch-1",stride).ok,"fixed cadence bind")
		for tick in range(stride,21,stride):
			check(feed(rate,rate_session,tick).ok,"fixed cadence sample")
		check(rate.view().history_size==int(10.0/float(stride))+1,"bounded two-second cadence")
		check(driver(rate,0).started==1 and driver(rate,0).active.rival==1,"stable episode across cadence")
	check(not m.view().motion_authorized and not m.view().sporting_ready,"never authorizes movement")
	print("BATTLE_MEMORY_039R1_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"synthetic":true,"sporting_ready":false}))
	if failures.is_empty(): print("BATTLE_MEMORY_039R1_PASS")
	quit(0 if failures.is_empty() else 1)
