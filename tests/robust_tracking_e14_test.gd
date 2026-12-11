extends SceneTree
const R=preload("res://scripts/experimental/race_robust_tracking_e14.gd")
const B=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const C=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func _initialize() -> void: call_deferred("run")
func reference(t: float,v: float,p: String) -> float:
	if p=="hold": return v
	if p=="wave": return v+4.0*sin(t*0.65)
	return v+6.0 if t<4.0 else (v-6.0 if t<8.0 else v+2.0)
func run() -> void:
	check(C.SEAM_TOL==1e-6,"strict C2")
	var data: Array=[]
	var trace: Array=[]
	for wet in [0.0,1.0]:
		var lim: Dictionary=L.limits(wet)
		for dt in [0.2,0.4,1.0]:
			# Enumerate nominal invariant set and verify fallback exactly.
			for v in [0.0,0.1,5.0,30.0,60.0,110.0,119.9,120.0]:
				for a in [float(lim.min_a),-1.0,0.0,1.0,float(lim.max_a)]:
					if R.viable(v,a,lim):
						var j: float=-a/2.0
						check(R.interval(v,a,j,2.0,lim),"backup full arm")
						check(R.viable(v+a*dt+0.5*j*dt*dt,a+j*dt,lim),"nominal K invariant")
			for speed in [30.0,60.0,90.0]:
				for profile in ["hold","change","wave"]:
					for mode in ["ideal","disturbed","noise_delay","combined","noise","delay","delay2_combined"]:
						for kind in ["e13","damped","mpc"]:
							var x: Dictionary={"s":100.0,"v":speed,"a":0.0}
							var history: Array=[x]
							var commands: Array=[]
							var count: int=0
							var compatible: int=0
							var rejected: int=0
							var unavailable: int=0
							var err: float=0.0
							var jerk_sq: float=0.0
							var stop: String="complete"
							var steps: int=int(round(12.0/dt))
							for k in range(steps):
								var delayed: bool=mode in ["noise_delay","combined","delay","delay2_combined"]
								var noisy: bool=mode in ["noise_delay","combined","noise","delay2_combined"]
								var disturbed: bool=mode in ["disturbed","combined","delay2_combined"]
								var lag: int=mini(k,2 if mode=="delay2_combined" else 1) if delayed else 0
								var idx: int=k-lag
								var vh: float=history[idx].v+(0.2*sin(1.7*k+0.2) if noisy else 0.0)
								var ah: float=history[idx].a+(0.1*cos(1.1*k+0.4) if noisy else 0.0)
								for h in range(idx,k):
									vh+=ah*dt+0.5*float(commands[h])*dt*dt
									ah+=float(commands[h])*dt
								var w: float=0.1 if disturbed else 0.0
								var ev: float=(0.2+lag*dt*0.1 if noisy else 0.0)+0.5*w*pow(lag*dt,2)
								var ea: float=(0.1 if noisy else 0.0)+w*lag*dt
								var target: float=reference(k*dt,speed,profile)
								var d: float=(0.1 if k%2==0 else -0.1) if disturbed and k%7==3 else 0.0
								check(absf(vh-float(x.v))<=ev+1e-10 and absf(ah-float(x.a))<=ea+1e-10,"estimation envelope")
								var cmd: Dictionary=R.command(kind,vh,ah,target,dt,wet,ev,ea,w)
								if kind=="e13" and not delayed and not noisy:
									var orig: Dictionary=B.plan(x,target,wet)
									check(cmd.ok==orig.within_proxy_limits and (not cmd.ok or cmd.j==orig.jerk_proxy_mps3),"exact E13 policy")
								var result: Dictionary=R.execute(x,cmd,dt,wet,d)
								check(not result.motion_authorized and not result.sporting_ready,"no authority")
								if not result.ok:
									check(result.state==x,"atomic veto")
									stop=result.reason
									trace.append({"kind":kind,"v":vh,"a":ah,"r":target,"dt":dt,"wet":wet,"ev":ev,"ea":ea,"w":w,"before":x,"d":d,"cmd":cmd,"ok":false})
									break
								var y: Dictionary=result.state
								if kind=="mpc": check(R.viable(y.v,y.a,lim),"robust first step in K")
								var fresh: Dictionary=L.candidate(y.v,y.a,0.0,wet)
								var audit: Dictionary=B.audit(x,y,result.arm,fresh,dt,wet)
								if audit.comparable:
									check(audit.splice_compatible==(d==0.0),"exact C2, disturbances rejected")
									check(audit.fresh_screen.status=="unknown" and not audit.motion_authorized,"unknown unchanged")
									compatible+=int(audit.splice_compatible)
									rejected+=int(not audit.splice_compatible)
								else: unavailable+=1
								trace.append({"kind":kind,"v":vh,"a":ah,"r":target,"dt":dt,"wet":wet,"ev":ev,"ea":ea,"w":w,"before":x,"after":y,"d":d,"cmd":cmd,"ok":true,"actual_j":result.actual_jerk,"comparable":audit.comparable,"compatible":audit.get("splice_compatible",false)})
								count+=1
								err+=absf(float(y.v)-target)
								jerk_sq+=pow(float(result.actual_jerk),2)
								commands.append(cmd.j)
								x=y
								history.append(x)
							check(count==compatible+rejected+unavailable,"accounting")
							data.append({"kind":kind,"wet":wet,"dt":dt,"speed":speed,"profile":profile,"mode":mode,"expected":steps,"steps":count,"sum_error":err,"jerk_sq":jerk_sq,"compatible":compatible,"rejected":rejected,"unavailable":unavailable,"stop":stop})
	# Counterexamples: no false feasibility or geometry authority.
	var lim: Dictionary=L.limits(0.0)
	check(not R.viable(119.9,1.0,lim),"outside K")
	check(not R.robust_first(120.0,0.0,0.0,1.0,lim,0.0,0.0,0.1),"robust boundary counterexample")
	check(not R.command("mpc",NAN,0.0,60.0,0.2,0.0).ok,"NaN reject")
	var x: Dictionary={"s":0.0,"v":60.0,"a":0.0}
	var y: Dictionary=B.execute(x,B.plan(x,60.0,0.0),1.0,0.0).state
	var f: Array=[]
	for h in [0.4,1.0,2.0]: f.append({"horizon_s":h,"cv_gap_m":8.0,"ca_gap_m":8.0,"cv_radius_m":1.0,"ca_radius_m":1.0})
	var audit: Dictionary=B.audit(x,y,B.plan(x,60.0,0.0),B.plan(y,60.0,0.0),1.0,0.0,[{"valid":true,"forecasts":f}])
	check(audit.splice_compatible and audit.fresh_screen.status=="veto" and not audit.motion_authorized,"exact seam cannot clear veto")
	var args: PackedStringArray=OS.get_cmdline_user_args()
	if not args.is_empty():
		var file:=FileAccess.open(args[0],FileAccess.WRITE)
		if file==null:
			printerr("report write failed")
			quit(1)
			return
		file.store_string(JSON.stringify({"checks":checks,"failures":failures,"matrix":data,"trace":trace,"sporting_ready":false}, "", true, true))
		file.close()
	print("E14_CHECKS ",checks," FAILURES ",failures," TRAJECTORIES ",data.size()," TRACE ",trace.size())
	if failures==0: print("ROBUST_TRACKING_E14_PASS")
	quit(0 if failures==0 else 1)
