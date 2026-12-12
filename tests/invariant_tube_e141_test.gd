extends SceneTree
const T=preload("res://scripts/experimental/race_invariant_tube_e141.gd")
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
		if failures<30: printerr("E141_FAIL ",label)
func _initialize() -> void: call_deferred("run")
func reference(t: float,v: float,p: String) -> float:
	if p=="hold": return v
	if p=="wave": return v+4.0*sin(t*0.65)
	if p=="ramp": return v+minf(5.0,1.2*t)-maxf(0.0,t-5.0)*1.1
	if p=="chirp": return v+4.0*sin(0.15*t*t+0.4*t)
	if p=="pulse": return v+(5.0 if fmod(t,3.2)<1.1 else -3.0)
	return v+6.0 if t<4.0 else (v-6.0 if t<8.0 else v+2.0)
func run() -> void:
	check(C.SEAM_TOL==1e-6,"C2 unchanged")
	var rows: Array=[]
	var trace: Array=[]
	var certs: Array=[]
	var stress: Array=[]
	var args: PackedStringArray=OS.get_cmdline_user_args()
	var traced: bool=not args.is_empty()
	for wet in [0.0,1.0]:
		var lim: Dictionary=L.limits(wet)
		for dt in [0.2,0.4,1.0]:
			for lag in [0,1,2]:
				var c: Dictionary=T.certificate(dt,wet,lag)
				check(not c.is_empty(),"nonempty certificate")
				if c.is_empty(): continue
				certs.append(c)
				# Boundary samples of tightened K including its vertices.
				for a in [float(c.lo),0.0,float(c.hi),0.5*float(c.lo),0.5*float(c.hi)]:
					var low: float=maxf(c.mv,c.mv-2.0*a)+1e-7
					var high: float=minf(120.0-c.mv,120.0-c.mv-2.0*a)-1e-7
					for v in [low,0.5*(low+high),high]:
						check(T.viable(v,a,c),"K sample")
						var p: Dictionary=T.command(v,a,v,a,60.0,c,true)
						check(p.ok and T.viable(p.get("next_v",NAN),p.get("next_a",NAN),c),"backup recursively feasible")
				check(not T.recover(120.0,0.0,0.0,0.0,c).ok,"boundary recovery rejected")
				check(not T.recover(60.0,0.0,20.0,20.0,c).ok,"uncertain recovery rejected")
				var rec: Dictionary=T.recover(60.0,0.0,c.ev,c.ea,c)
				check(rec.ok and rec.new_segment and not rec.motion_authorized,"certified independent recovery")
				var x0: Dictionary={"s":0.0,"v":60.0,"a":0.0}
				var u: Dictionary=T.command(60.0,0.0,60.0,0.0,60.0,c)
				check(not T.execute(x0,60.0,0.0,60.0,0.0,u,c,0.11).ok,"out-of-bound disturbance veto")
				check(not T.execute(x0,60.0,0.0,70.0,0.0,u,c,0.0).ok,"bad sensor envelope veto")
				var tampered: Dictionary=u.duplicate(true)
				tampered.j+=0.1
				check(not T.execute(x0,60.0,0.0,60.0,0.0,tampered,c,0.0).ok,"tampered control veto")
				check(not T.command(60.0,0.0,110.0,0.0,60.0,c).ok,"inconsistent observation rejected without oracle")
				check(not T.execute(x0,60.0,0.0,60.0,0.0,{"ok":true},c,0.0).ok,"malformed command rejected")
				# Recover after an unavailable old intention, with full certified
				# observation error; start a separate lab segment, not a splice.
				var recovered_state: Dictionary={"s":100.0,"v":60.0+c.ev,"a":c.ea}
				var recovery_cmd: Dictionary=T.command(rec.v,rec.a,60.0,0.0,60.0,c,true)
				var recovery_step: Dictionary=T.execute(recovered_state,rec.v,rec.a,60.0,0.0,recovery_cmd,c,c.w)
				check(recovery_step.ok and not recovery_step.motion_authorized,"recovery executes certified backup only")
				# Exercise extreme initial errors, sensor-error corners, persistent
				# jerk signs, and nominal near-boundary states. All are oracle
				# fixtures, not a claim that a live sensor can see actual error.
				for axis in [[1.0,0.0],[0.0,1.0],[1.0,2.0],[-1.0,2.0]]:
					var e: Array=[0.0,0.0]
					for g in c.gens:
						var sign_g: float=1.0 if axis[0]*g[0]+axis[1]*g[1]>=0.0 else -1.0
						e[0]+=sign_g*g[0]
						e[1]+=sign_g*g[1]
					for edge in [-1.0,1.0]:
						var aa: float=c.lo if edge<0.0 else c.hi
						var vv: float=maxf(c.mv,c.mv-2.0*aa)+1e-7 if edge<0.0 else minf(120.0-c.mv,120.0-c.mv-2.0*aa)-1e-7
						var z: Array=[vv,aa]
						var xx: Dictionary={"s":0.0,"v":vv+edge*e[0],"a":aa+edge*e[1]}
						for k in range(40):
							var vh: float=xx.v+edge*c.ev
							var ah: float=xx.a+edge*c.ea
							var cc: Dictionary=T.command(z[0],z[1],vh,ah,0.0 if edge<0.0 else 120.0,c,true)
							var yy: Dictionary=T.execute(xx,z[0],z[1],vh,ah,cc,c,edge*c.w)
							check(cc.ok and yy.ok,"edge persistent robust backup")
							if not yy.ok: break
							if traced: stress.append({"dt":dt,"wet":wet,"lag":lag,"edge":edge,"axis":axis,"k":k,"x":xx,"z":z,"obs":{"v":vh,"a":ah},"cmd":cc,"d":edge*c.w,"y":yy.state,"actual_j":yy.actual_jerk})
							xx=yy.state
							z=[cc.next_v,cc.next_a]
			for speed in [30.0,60.0,90.0]:
				for profile in ["hold","change","wave","ramp","chirp","pulse"]:
					for mode in ["ideal","noise_delay","persistent","mismatch"]:
						var lag: int=0 if mode=="ideal" else (1 if mode=="noise_delay" else 2)
						var c: Dictionary=T.certificate(dt,wet,lag)
						if c.is_empty(): continue
						for kind in ["e14","tube"]:
							var x: Dictionary={"s":100.0,"v":speed,"a":0.0}
							var z: Array=[speed,0.0]
							var history: Array=[x]
							var issued: Array=[]
							var count: int=0
							var err: float=0.0
							var compat: int=0
							var rejected: int=0
							var unavailable: int=0
							var stop: String="complete"
							var jsq: float=0.0
							var steps: int=int(round(12.0/dt))
							for k in range(steps):
								var idx: int=maxi(0,k-lag)
								var nv: float=0.0 if mode=="ideal" else 0.2*sin(1.7*k+0.2+speed)
								var na: float=0.0 if mode=="ideal" else 0.1*cos(1.1*k+0.4+speed)
								var obs: Dictionary=T.estimate(history[idx].v+nv,history[idx].a+na,issued.slice(idx,k),c)
								check(not obs.is_empty() and absf(obs.v-x.v)<=c.ev+1e-10 and absf(obs.a-x.a)<=c.ea+1e-10,"causal envelope")
								var r: float=reference(k*dt,speed,profile)
								var cmd: Dictionary=T.command(z[0],z[1],obs.v,obs.a,r,c) if kind=="tube" else R.command("mpc",obs.v,obs.a,r,dt,wet,c.ev,c.ea,c.w)
								var d: float=0.0
								if mode=="persistent": d=0.1 if k%11<6 else -0.1
								if mode=="mismatch" and cmd.ok: d=0.06*float(cmd.j)/float(lim.max_jerk)+0.04*sin(0.8*k+0.3)
								var step: Dictionary=T.execute(x,z[0],z[1],obs.v,obs.a,cmd,c,d) if kind=="tube" else R.execute(x,cmd,dt,wet,d)
								check(not step.motion_authorized and not step.sporting_ready,"authority blocked")
								var row: Dictionary={"kind":kind,"wet":wet,"dt":dt,"lag":lag,"mode":mode,"profile":profile,"speed":speed,"k":k,"x":x,"z":z,"obs":obs,"r":r,"cmd":cmd,"d":d,"ok":step.ok}
								if not step.ok:
									check(step.state==x,"atomic veto")
									stop=step.reason
									if traced: trace.append(row)
									break
								var y: Dictionary=step.state
								if kind=="tube":
									check(T.viable(cmd.next_v,cmd.next_a,c),"nominal K next")
									check(T.contains_box(y.v-cmd.next_v,y.a-cmd.next_a,0.0,0.0,c),"tube membership")
									z=[cmd.next_v,cmd.next_a]
								var fresh: Dictionary=L.candidate(y.v,y.a,0.0,wet)
								var audit: Dictionary=B.audit(x,y,step.arm,fresh,dt,wet)
								if audit.comparable:
									var expected: bool=absf(d*dt)<=C.SEAM_TOL and absf(0.5*d*dt*dt)<=C.SEAM_TOL and absf(d*dt*dt*dt/6.0)<=C.SEAM_TOL
									check(audit.splice_compatible==expected,"strict C2 classification")
									check(audit.fresh_screen.status=="unknown" and not audit.motion_authorized,"unknown persists")
									compat+=int(audit.splice_compatible)
									rejected+=int(not audit.splice_compatible)
								else: unavailable+=1
								count+=1
								err+=absf(y.v-r)
								jsq+=pow(float(step.actual_jerk),2)
								row.merge({"y":y,"actual_j":step.actual_jerk,"comparable":audit.comparable,"compatible":audit.get("splice_compatible",false)},true)
								if traced: trace.append(row)
								x=y
								history.append(y)
								issued.append(cmd.j)
							check(count==compat+rejected+unavailable,"accounting")
							if kind=="tube": check(count==steps,"tube recursive trajectory")
							rows.append({"kind":kind,"wet":wet,"dt":dt,"speed":speed,"profile":profile,"mode":mode,"steps":count,"expected":steps,"sum_error":err,"jerk_sq":jsq,"compatible":compat,"rejected":rejected,"unavailable":unavailable,"stop":stop})
	# Original forecast veto and strict independent segment behavior.
	var x: Dictionary={"s":0.0,"v":60.0,"a":0.0}
	var y: Dictionary=B.execute(x,B.plan(x,60.0,0.0),1.0,0.0).state
	var fs: Array=[]
	for h in [0.4,1.0,2.0]: fs.append({"horizon_s":h,"cv_gap_m":8.0,"ca_gap_m":8.0,"cv_radius_m":1.0,"ca_radius_m":1.0})
	var audit: Dictionary=B.audit(x,y,B.plan(x,60.0,0.0),B.plan(y,60.0,0.0),1.0,0.0,[{"valid":true,"forecasts":fs}])
	check(audit.splice_compatible and audit.fresh_screen.status=="veto" and not audit.motion_authorized,"C2 never overrides forecast veto")
	check(T.certificate(NAN,0.0,0).is_empty() and T.certificate(0.4,0.0,3).is_empty(),"invalid certificate inputs")
	if traced:
		var f:=FileAccess.open(args[0],FileAccess.WRITE)
		if f==null: quit(1); return
		f.store_string(JSON.stringify({"checks":checks,"failures":failures,"certs":certs,"rows":rows,"trace":trace,"stress":stress},"",true,true))
		f.close()
	print("E141_REPORT checks=",checks," failures=",failures," trajectories=",rows.size())
	if failures==0: print("INVARIANT_TUBE_E141_PASS")
	quit(0 if failures==0 else 1)
