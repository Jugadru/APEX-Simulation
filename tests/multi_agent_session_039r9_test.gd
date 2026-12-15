extends SceneTree
const Session=preload("res://scripts/experimental/race_multi_agent_session_039r9.gd")
const Abort=preload("res://scripts/experimental/race_safe_abort_session_039r8.gd")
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
		printerr("MULTI_AGENT_SESSION_039R9_FAIL ",label)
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
	var s=FixtureSession.new()
	s.race.frame=frame(0,2)
	var candidate=Session.new()
	check(not candidate.graph_view().valid,"unbound graph")
	check(candidate.begin(s,"epoch",1).ok,"bind")
	check(not candidate.graph_view().valid and candidate.local_agent_view(0).valid and not candidate.local_agent_view(0).rear_observed,"warmup no fabricated rear")
	for tick in range(1,10):
		s.tick=tick
		s.race.frame=frame(tick,2)
		check(candidate.sample(s,"epoch").ok,"accepted sample")
		var g: Dictionary=candidate.graph_view()
		check(g.valid and g.edges.size()==1 and g.groups==[[0,1]],"real pair graph")
		var local: Dictionary=candidate.local_agent_view(0)
		check(local.valid and local.own==driver(candidate.abort_view(),0),"own state preserved")
		check(not local.has("conflicts") and not local.has("proposals") and not local.has("groups"),"no global audit in local read")
		if tick==8:
			check(local.own.phase=="active","prior positive fixture")
			check(g.qualified_proposals>=1,"qualified intent represented")
		if tick==9:
			check(local.own.phase=="cooldown" and local.own.cancelled==1,"prior cancel preserved")
	var raw: PackedByteArray=var_to_bytes(candidate.graph_view())
	check(not candidate.sample(s,"epoch").ok and var_to_bytes(candidate.graph_view())==raw,"duplicate atomic")
	check(not candidate.sample(s,"wrong").ok and var_to_bytes(candidate.graph_view())==raw,"wrong epoch atomic")
	var reports: Array=[]
	for stride in [1,2,5]:
		for n in [2,3,4,12,24,40]:
			for wet in [0.0,1.0]:
				var a=FixtureSession.new()
				var b=FixtureSession.new()
				a.race.frame=frame(0,n,wet)
				b.race.frame=frame(0,n,wet)
				b.race.frame.cars.reverse()
				var eager=Session.new()
				var lazy=Session.new()
				var old=Abort.new()
				check(eager.begin(a,"grid",stride).ok and lazy.begin(b,"grid",stride).ok and old.begin(a,"grid",stride).ok,"grid bind")
				var cold: int=0
				var warm: int=0
				for k in range(1,6):
					a.tick=k*stride
					b.tick=a.tick
					a.race.frame=frame(a.tick,n,wet)
					b.race.frame=frame(b.tick,n,wet)
					b.race.frame.cars.reverse()
					check(eager.sample(a,"grid").ok and lazy.sample(b,"grid").ok and old.sample(a,"grid").ok,"sample")
					check(var_to_bytes(eager.abort_view())==var_to_bytes(old.abort_view()),"lifecycle parity")
					check(var_to_bytes(eager.view())==var_to_bytes(old.view()),"memory parity")
					var start: int=Time.get_ticks_usec()
					var g: Dictionary=eager.graph_view()
					cold+=Time.get_ticks_usec()-start
					start=Time.get_ticks_usec()
					var cached: Dictionary=eager.graph_view()
					warm+=Time.get_ticks_usec()-start
					check(var_to_bytes(g)==var_to_bytes(cached),"cached identical")
					check(g.valid and g.audit_only and not g.motion_authorized and not g.sporting_ready and not g.lateral_coverage,"passive graph")
					var pairs: int=0
					for d in old.defense_view().drivers: pairs+=d.threats.size()
					check(g.edges.size()==pairs,"exact rear coverage")
					check(g.indexed_pair_checks==g.conflicts.size() and g.indexed_pair_checks<=g.all_pairs_reference_checks,"no duplicate checks")
					var count: int=g.isolated
					for group in g.groups: count+=group.size()
					check(count==n,"component accounting")
					for d in eager.abort_view().drivers:
						var local: Dictionary=eager.local_agent_view(d.car_id)
						check(local.own==d and local.rear_observed and not local.motion_authorized,"local causal state")
				raw=var_to_bytes(eager.graph_view())
				check(raw==var_to_bytes(lazy.graph_view()),"permutation and read cadence invariant")
				check(var_to_bytes(eager.defense_view())==var_to_bytes(old.defense_view()),"defense parity")
				check(var_to_bytes(eager.replan_view())==var_to_bytes(old.replan_view()),"replan parity")
				var detached: Dictionary=eager.graph_view()
				detached.edges.clear()
				check(raw==var_to_bytes(eager.graph_view()),"detached graph")
				var own: Dictionary=eager.local_agent_view(0)
				var own_raw: PackedByteArray=var_to_bytes(own)
				own.own.clear()
				check(own_raw==var_to_bytes(eager.local_agent_view(0)),"detached local")
				reports.append({"cars":n,"stride":stride,"wetness":wet,"cold_mean_usec":float(cold)/5.0,"cached_mean_usec":float(warm)/5.0,"output_bytes":raw.size()})
	print("MULTI_AGENT_SESSION_039R9_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"grids":reports,"sporting_ready":false}))
	if failures.is_empty(): print("MULTI_AGENT_SESSION_039R9_PASS")
	quit(0 if failures.is_empty() else 1)
