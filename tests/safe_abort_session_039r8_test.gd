extends SceneTree
const Session=preload("res://scripts/experimental/race_safe_abort_session_039r8.gd")
const Defense=preload("res://scripts/experimental/race_adaptive_defense_session_039r7.gd")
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
		printerr("SAFE_ABORT_SESSION_039R8_FAIL ",label)
func car(id: int,progress: float) -> Dictionary:
	return {"id":id,"progress":progress,"pit_request":false,"risk_tolerance":100.0,"skill":100.0,"spatial_awareness":100.0,"wear":0.0,"driver_soul":{"version":"3.0","initiative":1.0,"confidence":1.0,"pressure":0.0,"focus":1.0}}
func frame(tick: int,n: int=4,wet: float=0.0) -> Dictionary:
	var t: float=float(tick)*0.2
	# Cars 0 and 2 pursue defender 1. Car 0 screens car 2.
	var cars: Array=[car(0,(100.0+60.0*t)/1000.0),car(1,(140.0+54.0*t)/1000.0)]
	if n>=3: cars.append(car(2,(94.0+59.0*t)/1000.0))
	if n>=4: cars.append(car(3,(155.0+49.0*t)/1000.0))
	for id in range(4,n): cars.append(car(id,(200.0+18.0*float(id-4)+54.0*t)/1000.0))
	return {"time":t,"track":{"code":"LAB","lap_km":1.0},"profile":"fixture","running":true,"finished":false,"cars":cars,"weather":{"wetness_factor":wet}}
func driver(result: Dictionary,id: int) -> Dictionary:
	for d in result.get("drivers",[]):
		if d.car_id==id: return d
	return {}
func run() -> void:
	var proposal: Dictionary=Session._proposal({"intent":"observe_candidate","selected_rival":1},{"intent":"consider_early_defense","nearest_id":2})
	check(proposal.reason=="conflicting_intents" and not proposal.ready,"conflict not arbitrated")
	var attack: Dictionary=Session._proposal({"intent":"observe_candidate","selected_rival":1},{})
	var cmp: Dictionary={"name":"gain","comparable":true,"fresh_within_latest_proxy_limits":true,"fixed_within_latest_proxy_limits":true,"fresh_screen":{"status":"no_sampled_veto"},"fixed_screen":{"status":"no_sampled_veto"},"splice_compatible":false}
	var gate: Dictionary=Session._gate(attack,{"comparisons":[cmp]})
	check(gate.ready and not gate.continuation_compatible,"new diagnostic not splice authority")
	cmp.fresh_screen.status="veto"
	check(Session._gate(attack,{"comparisons":[cmp]}).reason=="forecast_veto","forecast veto")
	cmp.fresh_screen.status="unknown"
	check(not Session._gate(attack,{"comparisons":[cmp]}).ready,"unknown blocks")
	check(Session._gate(attack,{}).reason=="unavailable_plan","missing plan blocks")
	var s=FixtureSession.new()
	s.race.frame=frame(0,2)
	var candidate=Session.new()
	check(candidate.begin(s,"epoch",1).ok,"bind active fixture")
	for tick in range(1,10):
		s.tick=tick
		s.race.frame=frame(tick,2)
		check(candidate.sample(s,"epoch").ok,"accepted causal fixture")
		var d: Dictionary=driver(candidate.abort_view(),0)
		if tick==3: check(d.phase=="building","start fresh evidence")
		if tick==8: check(d.phase=="active" and d.opened==1,"open after fresh second")
		if tick==9: check(d.phase=="cooldown" and d.cancelled==1 and d.last_cancel=="incompatible_continuation","live proxy seam cancels")
	var frozen: PackedByteArray=var_to_bytes(candidate.abort_view())
	check(not candidate.sample(s,"epoch").ok and var_to_bytes(candidate.abort_view())==frozen,"duplicate atomic")
	check(not candidate.sample(s,"wrong").ok and var_to_bytes(candidate.abort_view())==frozen,"epoch atomic")
	var reports: Array=[]
	for stride in [1,2,5]:
		for n in [2,3,4,12,24,40]:
			for wet in [0.0,1.0]:
				s=FixtureSession.new()
				s.race.frame=frame(0,n,wet)
				var eager=Session.new()
				var lazy=Session.new()
				var old=Defense.new()
				check(eager.begin(s,"grid",stride).ok and lazy.begin(s,"grid",stride).ok and old.begin(s,"grid",stride).ok,"grid bind")
				var elapsed: int=0
				for k in range(1,6):
					s.tick=k*stride
					s.race.frame=frame(s.tick,n,wet)
					var start: int=Time.get_ticks_usec()
					check(eager.sample(s,"grid").ok,"sample")
					elapsed+=Time.get_ticks_usec()-start
					check(lazy.sample(s,"grid").ok and old.sample(s,"grid").ok,"paired sample")
					var view: Dictionary=eager.abort_view()
					check(view.valid and view.drivers.size()==n and not view.motion_authorized and not view.sporting_ready and not view.lateral_coverage,"passive roster")
					check(var_to_bytes(eager.view())==var_to_bytes(old.view()),"memory parity")
					for d in view.drivers:
						check(d.opened>=d.cancelled and d.opened-d.cancelled==int(d.phase=="active"),"episode accounting")
				var raw: PackedByteArray=var_to_bytes(eager.abort_view())
				check(raw==var_to_bytes(lazy.abort_view()),"read cadence invariant")
				check(var_to_bytes(eager.defense_view())==var_to_bytes(old.defense_view()),"defense parity")
				check(var_to_bytes(eager.replan_view())==var_to_bytes(old.replan_view()),"replan parity")
				check(var_to_bytes(eager.utility_view())==var_to_bytes(old.utility_view()),"utility parity")
				var detached: Dictionary=eager.abort_view()
				detached.drivers.clear()
				check(raw==var_to_bytes(eager.abort_view()),"detached")
				reports.append({"cars":n,"stride":stride,"wetness":wet,"sample_mean_usec":float(elapsed)/5.0,"output_bytes":raw.size()})
	print("SAFE_ABORT_SESSION_039R8_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":reports,"sporting_ready":false}))
	if failures.is_empty(): print("SAFE_ABORT_SESSION_039R8_PASS")
	quit(0 if failures.is_empty() else 1)
