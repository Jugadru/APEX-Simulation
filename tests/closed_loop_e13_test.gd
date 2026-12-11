extends SceneTree
const Lab=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const Longitudinal=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const Compare=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("CLOSED_LOOP_E13_FAIL ",label)
func reference(t: float,v: float,profile: String) -> float:
	if profile=="hold": return v
	if t<4.0: return v+6.0
	if t<8.0: return v-6.0
	return v+2.0
func run() -> void:
	check(Compare.SEAM_TOL==0.000001,"original C2 tolerance")
	var x: Dictionary={"s":100.0,"v":60.0,"a":0.0}
	var arm: Dictionary=Lab.plan(x,60.0,0.0)
	var frozen: PackedByteArray=var_to_bytes(x)
	var bad: Dictionary=Lab.execute(x,arm,0.2,0.0,7.0)
	check(not bad.ok and bad.state==x and var_to_bytes(x)==frozen,"actual jerk veto atomic")
	check(not Lab.execute(x,arm,0.0,0.0).ok,"zero interval")
	check(not Lab.execute(x,arm,1.1,0.0).ok,"oversized interval")
	check(not Lab.execute(x,arm,0.2,NAN).ok,"nonfinite weather")
	check(not Lab.execute({"s":100.0,"v":61.0,"a":0.0},arm,0.2,0.0).ok,"stale command veto")
	check(not Lab.plan(x,INF,0.0).within_proxy_limits,"invalid reference")
	var tampered: Dictionary=arm.duplicate(true)
	tampered.jerk_proxy_mps3=1.0
	check(not Lab.execute(x,tampered,0.2,0.0).ok,"inconsistent jerk rejected")
	var high: Dictionary={"s":0.0,"v":119.9,"a":0.0}
	check(not Lab.execute(high,Lab.plan(high,119.9,0.0),1.0,0.0,1.0).ok,"actual speed veto")
	var interior: Dictionary={"s":0.0,"v":119.99,"a":0.2}
	var interior_plan: Dictionary=Lab.plan(interior,111.99,0.0)
	check(interior_plan.within_proxy_limits,"interior control plan feasible")
	var interior_step: Dictionary=Lab.execute(interior,interior_plan,1.0,0.0,1.7)
	check(not interior_step.ok and interior_step.reason=="actual_interval_limit_veto" and interior_step.state==interior,"interior speed extremum veto")
	var wet: Dictionary={"s":0.0,"v":60.0,"a":2.0}
	check(not Lab.execute(wet,Lab.plan(wet,64.0,1.0),0.2,1.0,0.2).ok,"actual acceleration veto")
	var y: Dictionary=Lab.execute(x,arm,1.0,0.0).state
	var f: Array=[]
	for h in [0.4,1.0,2.0]: f.append({"horizon_s":h,"cv_gap_m":8.0,"ca_gap_m":8.0,"cv_radius_m":1.0,"ca_radius_m":1.0})
	var veto: Dictionary=Lab.audit(x,y,arm,Lab.plan(y,60.0,0.0),1.0,0.0,[{"valid":true,"forecasts":f}])
	check(veto.splice_compatible and veto.fresh_screen.status=="veto" and not veto.motion_authorized,"exact seam does not clear forecast veto")
	var perturbed: Dictionary=y.duplicate(true)
	perturbed.s+=2e-6
	check(not Lab.audit(x,perturbed,arm,Lab.plan(perturbed,60.0,0.0),1.0,0.0).splice_compatible,"position tolerance unchanged")
	perturbed=y.duplicate(true)
	perturbed.v+=2e-6
	check(not Lab.audit(x,perturbed,arm,Lab.plan(perturbed,60.0,0.0),1.0,0.0).splice_compatible,"speed tolerance unchanged")
	perturbed=y.duplicate(true)
	perturbed.a+=2e-6
	check(not Lab.audit(x,perturbed,arm,Lab.plan(perturbed,60.0,0.0),1.0,0.0).splice_compatible,"acceleration tolerance unchanged")
	var reports: Array=[]
	var trace: Array=[]
	var include_trace: bool=OS.get_cmdline_user_args().has("--trace")
	for wetness in [0.0,1.0]:
		for dt in [0.2,0.4,1.0]:
			for speed in [30.0,60.0,90.0]:
				for profile in ["hold","change"]:
					for mode in ["ideal","disturbed"]:
						var s: Dictionary={"s":100.0,"v":speed,"a":0.0}
						var count: int=0
						var compatible: int=0
						var rejected: int=0
						var unavailable: int=0
						var alternate_comparable: int=0
						var alternate_compatible: int=0
						var common_count: int=0
						var previous_fresh: Dictionary={}
						var common_actual: int=0
						var common_alt: int=0
						var error: float=0.0
						var perturbations: int=0
						var stop_reason: String="complete"
						var steps: int=int(round(12.0/dt))
						for k in range(steps):
							var t: float=k*dt
							var target: float=reference(t,speed,profile)
							var plan: Dictionary=Lab.plan(s,target,wetness)
							if k>0: check(var_to_bytes(plan)==var_to_bytes(previous_fresh),"replan used at next accepted step")
							var prior: PackedByteArray=var_to_bytes(s)
							# Opposite reference produces a genuinely unused candidate.
							var alt: Dictionary=Lab.plan(s,clampf(2.0*float(s.v)-target+1.0,0.0,120.0),wetness)
							var delta: float=0.0
							if mode=="disturbed" and k%7==3: delta=0.1 if k%2==0 else -0.1
							var step: Dictionary=Lab.execute(s,plan,dt,wetness,delta)
							check(var_to_bytes(s)==prior and var_to_bytes(step)==var_to_bytes(Lab.execute(s,plan,dt,wetness,delta)),"deterministic detached step")
							if not step.ok:
								check(step.state==s,"atomic unavailable interval")
								stop_reason=step.reason
								break
							count+=1
							perturbations+=int(delta!=0.0)
							var observed: Dictionary=step.state
							var fresh: Dictionary=Lab.plan(observed,reference((k+1)*dt,speed,profile),wetness)
							previous_fresh=fresh
							var actual: Dictionary=Lab.audit(s,observed,plan,fresh,dt,wetness)
							var unused: Dictionary=Lab.audit(s,observed,alt,fresh,dt,wetness)
							if not actual.comparable: unavailable+=1
							else:
								compatible+=int(actual.splice_compatible)
								rejected+=int(not actual.splice_compatible)
								check(actual.splice_compatible==(delta==0.0),"executed exact vs disturbed continuation")
								check(actual.fresh_screen.status=="unknown" and not actual.motion_authorized and not actual.sporting_ready,"no clearance from plant")
							if unused.comparable:
								alternate_comparable+=1
								alternate_compatible+=int(unused.splice_compatible)
							if actual.comparable and unused.comparable:
								common_count+=1
								common_actual+=int(actual.splice_compatible)
								common_alt+=int(unused.splice_compatible)
							error+=absf(float(observed.v)-target)
							if include_trace: trace.append({"before":s,"after":observed,"dt":dt,"wet":wetness,"jerk":step.actual_jerk,"command":plan.jerk_proxy_mps3,"disturbance":delta,"target":target,"actual_comparable":actual.comparable,"actual_compatible":actual.get("splice_compatible",false),"alternate_comparable":unused.comparable,"alternate_jerk":alt.get("jerk_proxy_mps3"),"alternate_compatible":unused.get("splice_compatible",false)})
							# A mismatch terminates the old intention. The fresh reference
							# below starts an independent lab segment, never an authorized splice.
							s=observed
						check(count==compatible+rejected+unavailable,"accounting")
						check(count==steps,"full isolated trajectory")
						check(common_count==steps,"full common support")
						check(compatible==steps-perturbations and rejected==perturbations,"all executed seams classified")
						check(alternate_compatible==0,"unused candidate never accepted in this fixture")
						reports.append({"wet":wetness,"dt":dt,"speed":speed,"profile":profile,"mode":mode,"steps":count,"compatible":compatible,"rejected":rejected,"unavailable":unavailable,"alternate_comparable":alternate_comparable,"alternate_compatible":alternate_compatible,"common_comparable":common_count,"common_actual_compatible":common_actual,"common_alt_compatible":common_alt,"perturbations":perturbations,"tracking_mae":error/maxf(1.0,count),"stop_reason":stop_reason})
	print("CLOSED_LOOP_E13_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"matrix":reports,"trace":trace,"sporting_ready":false}))
	if failures.is_empty(): print("CLOSED_LOOP_E13_PASS")
	quit(0 if failures.is_empty() else 1)
