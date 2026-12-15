extends SceneTree
const S=preload("res://scripts/experimental/race_switching_tube_e143.gd")
const A=preload("res://scripts/experimental/race_adaptive_tube_e142.gd")
const T=preload("res://scripts/experimental/race_invariant_tube_e141.gd")
const B=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const C=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
const DEV=[313,617,911,1601]
const VALID=[1201,2401,4099,8191]
const CONFIRM=[10007,20011,30011,40009]
const CONFIRM_POLICIES=["legacy_fixed","legacy_guarded","smooth_4"]
const STEPS=30
var checks: int=0
var failures: int=0
var detailed: bool=false
var trace: Array=[]
var stress: Array=[]
func check(ok: bool,msg: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=20: printerr("E143_FAIL ",msg)
func _initialize() -> void: call_deferred("run")
func ref(t: float,v: float,p: String) -> float:
	if p=="ramp": return v+minf(6.0,1.2*t)-maxf(0.0,t-5.0)*1.1
	if p=="chirp": return v+4.0*sin(0.15*t*t+0.4*t)
	if p=="pulse": return v+(5.0 if fmod(t,3.2)<1.1 else -3.0)
	return v+6.0 if t<4.0 else (v-6.0 if t<8.0 else v+2.0)
# Park-Miller generator: identical independent draws in Python and Godot.
func inputs(seed_id: int,scenario: String) -> Array:
	var out: Array=[]; var state: int=seed_id
	for k in range(STEPS):
		var q: Array=[]
		for i in range(6):
			state=(state*48271)%2147483647; q.append(state)
		var h: float=A.HS[q[0]%3] if scenario=="switch" else 0.4
		var wet: float=float(q[1]%2) if scenario=="switch" else (1.0 if scenario=="wet" else 0.0)
		out.append({"h":h,"wet":wet,"lag":q[2]%3,"nv":0.4*q[3]/2147483647.0-0.2,"na":0.2*q[4]/2147483647.0-0.1,"d":0.08*q[5]/2147483647.0-0.04})
	return out
func policies() -> Array:
	var ps: Array=[{"name":"legacy_fixed","legacy":true,"refined":false,"p":S.policy(false,false,0)}, {"name":"legacy_guarded","legacy":true,"refined":false,"p":S.policy(true,true,1)}]
	for rad in range(2):
		for gain in range(2):
			for extrap in range(2):
				ps.append({"name":"f%d%d%d"%[rad,gain,extrap],"legacy":false,"refined":false,"p":S.policy(bool(rad),bool(gain),extrap)})
	for row in [["refined_111",1,0.0,0.0],["refined_110",0,0.0,0.0],["refined_switch",2,0.0,0.0],["smooth_1",2,0.1,0.05],["smooth_2",2,0.5,0.2],["smooth_3",2,1.5,0.5],["smooth_4",2,3.0,1.0],["smooth_5",2,6.0,2.0],["smooth_6",2,3.0,0.1],["smooth_7",2,0.5,2.0]]:
		ps.append({"name":row[0],"legacy":false,"refined":true,"p":S.policy(true,true,row[1],row[2],row[3])})
	return ps
func audit(x: Dictionary,y: Dictionary,h: float,wet: float,d: float) -> Dictionary:
	var fresh: Dictionary=L.candidate(y.state.v,y.state.a,0.0,wet)
	var a: Dictionary=B.audit(x,y.state,y.arm,fresh,h,wet)
	var expected: bool=absf(d*h)<=C.SEAM_TOL and absf(0.5*d*h*h)<=C.SEAM_TOL and absf(d*h*h*h/6.0)<=C.SEAM_TOL
	check(a.comparable and a.splice_compatible==expected and not a.motion_authorized and a.fresh_screen.status=="unknown","strict C2")
	return a
func stress_step(c: Dictionary,x: Dictionary,z: Array,alpha: float,h: float,wet: float,elapsed: float,sv: float,sa: float,d: float,p: Dictionary) -> Dictionary:
	var ev: float=0.2+0.1*elapsed+0.05*elapsed*elapsed; var ea: float=0.1+0.1*elapsed
	var ob: Dictionary={"v":x.v+sv*ev,"a":x.a+sa*ea,"ev":ev,"ea":ea,"t":elapsed}
	var cmd: Dictionary=S.command(z,ob,60.0,0.0,h,wet,alpha,c,p,0.0,true,true)
	var y: Dictionary=S.execute(x,z,ob,cmd,h,wet,alpha,c,p,d)
	check(cmd.ok and y.ok and not y.motion_authorized and not y.sporting_ready,"boundary backup")
	if not y.ok:
		check(y.state==x,"atomic stress veto"); return {}
	var au: Dictionary=audit(x,y,h,wet,d)
	if detailed: stress.append({"refined":c.refined,"floor":c.wet_floor,"h":h,"wet":wet,"x":x,"z":z,"alpha":alpha,"obs":ob,"cmd":cmd,"y":y.state,"d":d,"actual_j":y.actual_jerk,"p":p,"compatible":au.splice_compatible})
	return {"x":y.state,"z":cmd.next_z,"alpha":cmd.next_alpha}
func run() -> void:
	var args:=OS.get_cmdline_user_args(); detailed=not args.is_empty()
	var split: String=args[1] if args.size()>1 else "all"
	if split not in ["all","dev","validation","stress","confirm"]: quit(2); return
	var seeds: Array=DEV if split=="dev" else (VALID if split=="validation" else (CONFIRM if split=="confirm" else ([] if split=="stress" else DEV+VALID+CONFIRM)))
	var do_stress: bool=split in ["all","stress"]
	check(C.SEAM_TOL==1e-6,"C2 unchanged")
	var certs: Array=[]; var legacy: Array=[]; var stress_n: int=0
	for refined in [false,true]:
		for floor_w in [0.0,1.0]:
			var c: Dictionary=S.certificate(floor_w,refined)
			check(not c.is_empty(),"certificate")
			if c.is_empty(): quit(1); return
			certs.append(c)
			if not refined: legacy.append(A.certificate(floor_w))
			for m in c.modes: check(m.slack>S.PAD,"facet certificate")
			if refined:
				for i in range(3): check(c.margins[i]<=certs[int(floor_w)].margins[i]+1e-8,"no worse common margin")
			var ob: Dictionary={"v":60.0,"a":0.0,"ev":0.6,"ea":0.3,"t":2.0}
			var p: Dictionary=S.policy(true,true,2,0.5,0.2)
			var rec: Dictionary=S.recover(ob,c)
			check(rec.ok and rec.new_segment and not rec.motion_authorized,"full box recovery")
			var cmd: Dictionary=S.command(rec.z,ob,60.0,0.0,0.4,floor_w,rec.alpha,c,p,0.0,true,true)
			check(S.execute({"s":0.0,"v":60.6,"a":0.3},rec.z,ob,cmd,0.4,floor_w,rec.alpha,c,p,0.1).ok,"recovery corner")
			var bad: Dictionary=ob.duplicate(true); bad.ev=0.0
			check(S.recover(bad,c).ok==false,"understated observer")
			check(not S.command(rec.z,ob,60.0,0.0,0.3,floor_w,rec.alpha,c,p,0.0,true).ok,"unknown cadence")
			if floor_w==0.0: check(not S.command(rec.z,ob,60.0,0.0,0.4,1.0,rec.alpha,c,p,0.0,true).ok,"uncertified wet switch")
			var x: Dictionary={"s":0.0,"v":60.0,"a":0.0}
			check(not S.execute(x,rec.z,ob,cmd,0.4,floor_w,rec.alpha,c,p,0.11).ok,"excess disturbance")
			var tamper: Dictionary=cmd.duplicate(true); tamper.j+=0.01
			check(not S.execute(x,rec.z,ob,tamper,0.4,floor_w,rec.alpha,c,p,0.0).ok,"tampered jerk")
			print("E143_CERT refined=",refined," floor=",floor_w," vertices=",c.vertices.size())
			if not do_stress: continue
			# All vertices, each cadence, both gains (via elapsed bound),
			# both nominal boundary edges and all error-box corners, both d signs.
			for vert in c.vertices:
				for edge in [-1.0,1.0]:
					var aa: float=c.common.lo+1e-7 if edge<0 else c.common.hi-1e-7
					var vv: float=maxf(c.common.mv,c.common.mv-2.0*aa)+1e-7 if edge<0 else minf(120.0-c.common.mv,120.0-c.common.mv-2.0*aa)-1e-7
					var z: Array=[vv,aa]; var xx: Dictionary={"s":0.0,"v":vv+vert[0],"a":aa+vert[1]}
					for h in A.HS:
						for elapsed in [0.0,2.0]:
							for sv in [-1.0,1.0]:
								for sa in [-1.0,1.0]:
									for d in [-A.W,A.W]:
										var s: Dictionary=stress_step(c,xx,z,1.0,h,floor_w,elapsed,sv,sa,d,p)
										if not s.is_empty(): stress_n+=1
			# Persistent switched stress from each cardinal extreme (24 steps).
			for axis in [0,1]:
				for sign_v in [-1.0,1.0]:
					var vtx: Array=c.vertices[0]
					for vert in c.vertices:
						if sign_v*vert[axis]>sign_v*vtx[axis]: vtx=vert
					for edge in [-1.0,1.0]:
						var aa: float=c.common.lo+1e-7 if edge<0 else c.common.hi-1e-7
						var vv: float=maxf(c.common.mv,c.common.mv-2.0*aa)+1e-7 if edge<0 else minf(120.0-c.common.mv,120.0-c.common.mv-2.0*aa)-1e-7
						var z: Array=[vv,aa]; var xx: Dictionary={"s":0.0,"v":vv+vtx[0],"a":aa+vtx[1]}; var alpha: float=1.0
						for k in range(24):
							var step: Dictionary=stress_step(c,xx,z,alpha,A.HS[k%3],floor_w if k%2==0 else 0.0,2.0 if k%2==0 else 0.0,edge,-edge,edge*A.W,p)
							if step.is_empty(): break
							xx=step.x; z=step.z; alpha=step.alpha; stress_n+=1
	var expected_stress: int=0
	if do_stress:
		for c in certs: expected_stress+=c.vertices.size()*2*3*2*2*2*2+8*24
	check(stress_n==expected_stress,"complete stress")
	var rows: Array=[]; var ps: Array=policies(); var total_steps: int=0
	for scenario in ["dry","wet","switch"]:
		var floor_w: float=0.0 if scenario=="dry" else 1.0
		for seed_id in seeds:
			print("E143_SCENARIO ",scenario," seed=",seed_id)
			var seq: Array=inputs(seed_id,scenario)
			for speed in [30.0,90.0]:
				for profile in ["ramp","chirp","pulse","step"]:
					for pol in ps:
						if CONFIRM.has(seed_id) and not CONFIRM_POLICIES.has(pol.name): continue
						var p: Dictionary=pol.p; var c: Dictionary=certs[2*int(pol.refined)+int(floor_w)]
						var x: Dictionary={"s":100.0,"v":speed,"a":0.0}; var z: Array=[speed,0.0]; var alpha: float=0.0 if p.rad else 1.0
						var hist: Array=[x]; var js: Array=[]; var hs: Array=[]; var t: float=0.0; var prev_r: float=ref(0.0,speed,profile); var prev_slope: float=0.0; var prev_w: float=0.0
						var err: float=0.0; var jsq: float=0.0; var delta_sq: float=0.0; var n: int=0; var compatible: int=0; var rejected: int=0; var radii: float=0.0
						for k in range(seq.size()):
							var q: Dictionary=seq[k]; var h: float=q.h; var wet: float=q.wet; var idx: int=maxi(0,k-int(q.lag))
							var obs: Dictionary=A.observation(hist[idx].v+q.nv,hist[idx].a+q.na,js.slice(idx,k),hs.slice(idx,k))
							check(not obs.is_empty() and absf(obs.v-x.v)<=obs.ev+1e-10 and absf(obs.a-x.a)<=obs.ea+1e-10,"causal obs")
							var r: float=ref(t,speed,profile)
							var raw: float=0.0 if k==0 else (r-prev_r)/float(hs.back())
							var trend: float=A.guarded_slope(raw,prev_slope,hs.back()) if k>=2 else 0.0
							var prev: float=0.0 if k==0 else js.back()
							var changed: bool=k>0 and (h!=hs.back() or wet!=prev_w)
							var cmd: Dictionary=A.command(z,obs,r,trend,h,wet,alpha,legacy[int(floor_w)],p.rad) if pol.legacy else S.command(z,obs,r,trend,h,wet,alpha,c,p,prev,changed)
							var d: float=q.d+0.06*float(cmd.get("j",0.0))/float(L.limits(wet).max_jerk)
							var y: Dictionary=A.execute(x,z,obs,cmd,h,wet,alpha,legacy[int(floor_w)],d,p.rad) if pol.legacy else S.execute(x,z,obs,cmd,h,wet,alpha,c,p,d)
							check(cmd.ok and y.ok and not y.motion_authorized and not y.sporting_ready,"trajectory "+pol.name+" "+scenario)
							if not y.ok: check(y.state==x,"atomic veto"); break
							var au: Dictionary=audit(x,y,h,wet,d)
							compatible+=int(au.splice_compatible); rejected+=int(not au.splice_compatible)
							if detailed: trace.append({"scenario":scenario,"seed":seed_id,"speed":speed,"profile":profile,"kind":pol.name,"k":k,"t":t,"q":q,"x":x,"z":z,"alpha":alpha,"obs":obs,"r":r,"trend":trend,"prev":prev,"changed":changed,"cmd":cmd,"d":d,"y":y.state,"actual_j":y.actual_jerk,"compatible":au.splice_compatible})
							z=cmd.next_z; alpha=cmd.next_alpha; radii+=alpha
							x=y.state; hist.append(x); js.append(cmd.j); hs.append(h); t+=h; prev_r=r; prev_slope=raw; prev_w=wet; n+=1; err+=absf(x.v-r)*h; jsq+=pow(float(y.actual_jerk),2)*h; delta_sq+=pow(float(cmd.j)-prev,2)
						check(n==STEPS,"complete trajectory")
						total_steps+=n
						rows.append({"scenario":scenario,"seed":seed_id,"speed":speed,"profile":profile,"kind":pol.name,"steps":n,"time":t,"error":err,"jerk_sq":jsq,"delta_sq":delta_sq,"compatible":compatible,"rejected":rejected,"radii":radii})
	var expected_rows: int=0
	for seed_id in seeds: expected_rows+=3*2*4*(CONFIRM_POLICIES.size() if CONFIRM.has(seed_id) else ps.size())
	check(rows.size()==expected_rows and total_steps==rows.size()*STEPS,"matrix complete")
	# Old forecast veto and absence of authority even with exact C2.
	var x: Dictionary={"s":0.0,"v":60.0,"a":0.0}
	var y: Dictionary=B.execute(x,B.plan(x,60.0,0.0),1.0,0.0).state
	var fs: Array=[]
	for h in [0.4,1.0,2.0]: fs.append({"horizon_s":h,"cv_gap_m":8.0,"ca_gap_m":8.0,"cv_radius_m":1.0,"ca_radius_m":1.0})
	var au: Dictionary=B.audit(x,y,B.plan(x,60.0,0.0),B.plan(y,60.0,0.0),1.0,0.0,[{"valid":true,"forecasts":fs}])
	check(au.splice_compatible and au.fresh_screen.status=="veto" and not au.motion_authorized,"forecast veto")
	if detailed:
		var f:=FileAccess.open(args[0],FileAccess.WRITE)
		if f==null: quit(1); return
		f.store_string(JSON.stringify({"checks":checks,"failures":failures,"split":split,"certs":certs,"policies":ps,"rows":rows,"trace":trace,"stress":stress,"stress_count":stress_n},"",true,true)); f.close()
	print("E143_REPORT checks=",checks," failures=",failures," trajectories=",rows.size()," steps=",total_steps," trace=",trace.size()," stress=",stress_n)
	if failures==0: print("SWITCHING_TUBE_E143_PASS")
	quit(0 if failures==0 else 1)
