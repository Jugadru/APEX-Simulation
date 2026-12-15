extends SceneTree
const A=preload("res://scripts/experimental/race_adaptive_tube_e142.gd")
const T=preload("res://scripts/experimental/race_invariant_tube_e141.gd")
const B=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const C=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,msg: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=20: printerr("E142_FAIL ",msg)
func _initialize() -> void: call_deferred("run")
func ref(t: float,v: float,p: String) -> float:
	if p=="ramp": return v+minf(6.0,1.2*t)-maxf(0.0,t-5.0)*1.1
	if p=="chirp": return v+4.0*sin(0.15*t*t+0.4*t)
	if p=="pulse": return v+(5.0 if fmod(t,3.2)<1.1 else -3.0)
	if p=="hold": return v
	if p=="triangle": return v+3.0-absf(fmod(t,8.0)-4.0)*1.5
	return v+6.0 if t<4.0 else (v-6.0 if t<8.0 else v+2.0)
# All policies get the same exogenous draw sequence. Independent of commands.
func inputs(seed_id: int,scenario: String) -> Array:
	var rng:=RandomNumberGenerator.new(); rng.seed=seed_id
	var out: Array=[]
	for k in range(30):
		var h: float=A.HS[rng.randi_range(0,2)] if scenario=="switch" else 0.4
		var wet: float=float(rng.randi_range(0,1)) if scenario=="switch" else (1.0 if scenario=="wet" else 0.0)
		out.append({"h":h,"wet":wet,"lag":rng.randi_range(0,2),"nv":rng.randf_range(-0.2,0.2),"na":rng.randf_range(-0.1,0.1),"d":rng.randf_range(-0.04,0.04)})
	return out
func run() -> void:
	check(C.SEAM_TOL==1e-6,"C2")
	var args:=OS.get_cmdline_user_args()
	var trace: Array=[]; var rows: Array=[]; var stress: Array=[]; var certs: Array=[]
	for wet_floor in [0.0,1.0]:
		var c: Dictionary=A.certificate(wet_floor)
		check(not c.is_empty(),"certificate")
		if c.is_empty(): continue
		certs.append(c)
		for mode in c.modes: check(mode.slack>1e-8,"RPI slack")
		var unique: Array=[]
		for vertex in c.vertices:
			var found: bool=false
			for vtx in unique:
				if absf(vtx[0]-vertex[0])<1e-8 and absf(vtx[1]-vertex[1])<1e-8: found=true; break
			if not found: unique.append(vertex)
		check(unique.size()==20,"unique polygon vertices")
		var rec: Dictionary=A.recover(60.0,0.0,0.6,0.3,c)
		check(rec.ok and not rec.motion_authorized and rec.new_segment,"full box recovery")
		check(not A.recover(120.0,0.0,0.0,0.0,c).ok and not A.recover(60.0,0.0,10.0,0.3,c).ok,"invalid recovery")
		var obs: Dictionary={"v":60.0,"a":0.0,"t":2.0,"ev":0.6,"ea":0.3}
		var cmd: Dictionary=A.command([60.0,0.0],obs,60.0,0.0,0.4,wet_floor,1.0,c,true)
		check(cmd.ok,"valid command")
		var inconsistent: Dictionary=obs.duplicate(true); inconsistent.ev=0.0
		check(not A.command([60.0,0.0],inconsistent,60.0,0.0,0.4,wet_floor,1.0,c,true).ok,"understated observer bound")
		var recovery_x: Dictionary={"s":0.0,"v":60.6,"a":0.3}
		var recovery_cmd: Dictionary=A.command(rec.z,obs,60.0,0.0,0.4,wet_floor,rec.alpha,c,true,true)
		check(A.execute(recovery_x,rec.z,obs,recovery_cmd,0.4,wet_floor,rec.alpha,c,0.1,true).ok,"recovery full box corner")
		check(A.observation(60.0,0.0,[0.0],[0.3]).is_empty(),"uncertified history")
		var x: Dictionary={"s":0.0,"v":60.0,"a":0.0}
		check(not A.execute(x,[60.0,0.0],obs,cmd,0.4,wet_floor,1.0,c,0.11,true).ok,"disturbance veto")
		var tampered: Dictionary=cmd.duplicate(true); tampered.j+=0.1
		check(not A.execute(x,[60.0,0.0],obs,tampered,0.4,wet_floor,1.0,c,0.0,true).ok,"tamper veto")
		check(not A.command([60.0,0.0],obs,60.0,0.0,0.3,wet_floor,1.0,c,true).ok,"uncertified cadence")
		if wet_floor==0.0: check(not A.command([60.0,0.0],obs,60.0,0.0,0.4,1.0,1.0,c,true).ok,"uncertified wet transition")
		for phase in range(4):
			for vert in unique:
				for edge in [-1.0,1.0]:
					var aa: float=c.common.lo if edge<0 else c.common.hi
					var vv: float=maxf(c.common.mv,c.common.mv-2.0*aa)+1e-7 if edge<0 else minf(120.0-c.common.mv,120.0-c.common.mv-2.0*aa)-1e-7
					var z: Array=[vv,aa]; var alpha: float=1.0
					var xx: Dictionary={"s":0.0,"v":vv+vert[0],"a":aa+vert[1]}
					for k in range(24):
						var h: float=A.HS[(k+phase)%3]; var wet: float=wet_floor if (k+phase)%2==0 else 0.0
						var elapsed: float=2.0 if (k+phase)%2==0 else 0.0
						var ev: float=0.2+0.1*elapsed+0.05*elapsed*elapsed; var ea: float=0.1+0.1*elapsed
						var ob: Dictionary={"v":xx.v+edge*ev,"a":xx.a+edge*ea,"ev":ev,"ea":ea,"t":elapsed}
						var cc: Dictionary=A.command(z,ob,60.0,0.0,h,wet,alpha,c,true,true)
						var yy: Dictionary=A.execute(xx,z,ob,cc,h,wet,alpha,c,edge*A.W,true)
						check(cc.ok and yy.ok and not yy.motion_authorized,"switched edge backup")
						if not yy.ok: break
						if not args.is_empty(): stress.append({"phase":phase,"floor":wet_floor,"h":h,"wet":wet,"x":xx,"z":z,"alpha":alpha,"obs":ob,"cmd":cc,"y":yy.state,"d":edge*A.W,"actual_j":yy.actual_jerk})
						xx=yy.state; z=cc.next_z; alpha=cc.next_alpha
	for scenario in ["dry","wet","switch"]:
		var floor_w: float=0.0 if scenario=="dry" else 1.0
		var c: Dictionary=certs[int(floor_w)]
		var old: Dictionary=T.certificate(0.4,floor_w,2)
		for seed_id in [7,19,42,123,101,271,509,2026]:
			var seq: Array=inputs(seed_id,scenario)
			for speed in [30.0,90.0]:
				for profile in ["hold","step","ramp","chirp","pulse","triangle"]:
					for kind in (["fixed","adaptive","guarded"] if scenario=="switch" else ["e141","fixed","adaptive","guarded"]):
						var x: Dictionary={"s":100.0,"v":speed,"a":0.0}; var z: Array=[speed,0.0]
						var alpha: float=0.0 if kind in ["adaptive","guarded"] else 1.0
						var hist: Array=[x]; var js: Array=[]; var hs: Array=[]; var t: float=0.0; var prev_r: float=ref(0.0,speed,profile); var prev_slope: float=0.0
						var err: float=0.0; var jsq: float=0.0; var n: int=0; var compatible: int=0; var rejected: int=0; var radii: float=0.0; var arm_range: float=0.0
						for k in range(seq.size()):
							var q: Dictionary=seq[k]; var h: float=q.h; var wet: float=q.wet
							var idx: int=maxi(0,k-int(q.lag))
							var obs: Dictionary=A.observation(hist[idx].v+q.nv,hist[idx].a+q.na,js.slice(idx,k),hs.slice(idx,k))
							check(not obs.is_empty() and absf(obs.v-x.v)<=obs.ev+1e-10 and absf(obs.a-x.a)<=obs.ea+1e-10,"causal obs")
							var r: float=ref(t,speed,profile)
							var raw_slope: float=0.0 if k==0 else (r-prev_r)/float(hs.back())
							var slope: float=clampf(raw_slope,-2.0,2.0)
							if kind=="guarded": slope=A.guarded_slope(raw_slope,prev_slope,hs.back()) if k>=2 else 0.0
							var cmd: Dictionary=T.command(z[0],z[1],obs.v,obs.a,r,old) if kind=="e141" else A.command(z,obs,r,slope,h,wet,alpha,c,kind in ["adaptive","guarded"])
							var d: float=q.d+0.06*float(cmd.get("j",0.0))/float(L.limits(wet).max_jerk)
							var y: Dictionary=T.execute(x,z[0],z[1],obs.v,obs.a,cmd,old,d) if kind=="e141" else A.execute(x,z,obs,cmd,h,wet,alpha,c,d,kind in ["adaptive","guarded"])
							check(cmd.ok and y.ok and not y.motion_authorized and not y.sporting_ready,"trajectory accepted "+kind+" "+scenario)
							if not y.ok: check(y.state==x,"atomic veto"); break
							var fresh: Dictionary=L.candidate(y.state.v,y.state.a,0.0,wet)
							var audit: Dictionary=B.audit(x,y.state,y.arm,fresh,h,wet)
							var expected: bool=absf(d*h)<=C.SEAM_TOL and absf(0.5*d*h*h)<=C.SEAM_TOL and absf(d*h*h*h/6.0)<=C.SEAM_TOL
							check(audit.comparable and audit.splice_compatible==expected and not audit.motion_authorized and audit.fresh_screen.status=="unknown","strict C2")
							compatible+=int(audit.splice_compatible); rejected+=int(not audit.splice_compatible)
							if not args.is_empty(): trace.append({"scenario":scenario,"seed":seed_id,"speed":speed,"profile":profile,"kind":kind,"k":k,"t":t,"q":q,"x":x,"z":z,"alpha":alpha,"obs":obs,"r":r,"slope":slope,"cmd":cmd,"d":d,"y":y.state,"actual_j":y.actual_jerk,"compatible":audit.splice_compatible})
							if kind=="e141": z=[cmd.next_v,cmd.next_a]
							else:
								z=cmd.next_z; alpha=cmd.next_alpha; radii+=alpha; arm_range+=cmd.arm.hi-cmd.arm.lo
							x=y.state; hist.append(x); js.append(cmd.j); hs.append(h); t+=h; prev_r=r; prev_slope=raw_slope; n+=1; err+=absf(x.v-r)*h; jsq+=pow(float(y.actual_jerk),2)*h
						check(n==seq.size(),"complete")
						rows.append({"scenario":scenario,"seed":seed_id,"speed":speed,"profile":profile,"kind":kind,"steps":n,"time":t,"error":err,"jerk_sq":jsq,"compatible":compatible,"rejected":rejected,"radii":radii,"arm_range":arm_range})
	# Old forecast veto must win even over exact C2.
	var x: Dictionary={"s":0.0,"v":60.0,"a":0.0}
	var y: Dictionary=B.execute(x,B.plan(x,60.0,0.0),1.0,0.0).state
	var fs: Array=[]
	for h in [0.4,1.0,2.0]: fs.append({"horizon_s":h,"cv_gap_m":8.0,"ca_gap_m":8.0,"cv_radius_m":1.0,"ca_radius_m":1.0})
	var audit: Dictionary=B.audit(x,y,B.plan(x,60.0,0.0),B.plan(y,60.0,0.0),1.0,0.0,[{"valid":true,"forecasts":fs}])
	check(audit.splice_compatible and audit.fresh_screen.status=="veto" and not audit.motion_authorized,"forecast veto")
	if not args.is_empty():
		var f:=FileAccess.open(args[0],FileAccess.WRITE)
		if f==null: quit(1); return
		f.store_string(JSON.stringify({"checks":checks,"failures":failures,"certs":certs,"rows":rows,"trace":trace,"stress":stress},"",true,true)); f.close()
	print("E142_REPORT checks=",checks," failures=",failures," trajectories=",rows.size()," trace=",trace.size()," stress=",stress.size())
	if failures==0: print("ADAPTIVE_TUBE_E142_PASS")
	quit(0 if failures==0 else 1)
