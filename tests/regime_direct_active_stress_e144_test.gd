extends SceneTree
const S=preload("res://scripts/experimental/race_switching_tube_e143.gd")
const A=preload("res://scripts/experimental/race_adaptive_tube_e142.gd")
const T=preload("res://scripts/experimental/race_invariant_tube_e141.gd")
const B=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const C=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
const Q=preload("res://scripts/experimental/race_regime_policy_e144.gd")
const D=preload("res://scripts/experimental/race_regime_direct_e144.gd")
const P=preload("res://scripts/experimental/race_regime_certified_direct_e144.gd")
const STEPS=30
var checks: int=0
var failures: int=0
var detailed: bool=true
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
		var h: float=A.HS[q[0]%3] if scenario=="switch" else (A.HS[(floori(float(k)/6.0))%3] if scenario=="block" else 0.4)
		var wet: float=float(q[1]%2) if scenario=="switch" else (float((floori(float(k)/6.0))%2) if scenario=="block" else (1.0 if scenario=="wet" else 0.0))
		out.append({"h":h,"wet":wet,"lag":q[2]%3,"nv":0.4*q[3]/2147483647.0-0.2,"na":0.2*q[4]/2147483647.0-0.1,"d":0.08*q[5]/2147483647.0-0.04})
	return out
func audit(x: Dictionary,y: Dictionary,h: float,wet: float,d: float) -> Dictionary:
	var fresh: Dictionary=L.candidate(y.state.v,y.state.a,0.0,wet)
	var a: Dictionary=B.audit(x,y.state,y.arm,fresh,h,wet)
	var expected: bool=absf(d*h)<=C.SEAM_TOL and absf(0.5*d*h*h)<=C.SEAM_TOL and absf(d*h*h*h/6.0)<=C.SEAM_TOL
	check(a.comparable and a.splice_compatible==expected and not a.motion_authorized and a.fresh_screen.status=="unknown","strict C2")
	return a
func run() -> void:
	var args=OS.get_cmdline_user_args()
	if args.size()!=1: quit(2); return
	var certs: Array=[]; var legacy: Array=[]; var rows: Array=[]
	check(C.SEAM_TOL==1e-6,"C2 unchanged")
	for wet in [0.0,1.0]:
		var c=S.certificate(wet,true); certs.append(c); legacy.append(A.certificate(wet))
		check(not c.is_empty(),"refined certificate")
		for mode in c.modes: check(mode.slack>S.PAD,"common facet certificate")
		var ob={"v":60.0,"a":0.0,"ev":0.6,"ea":0.3,"t":2.0}
		var rec=P.recover(ob,c); var m=P.initial()
		check(rec.ok and rec.new_segment and rec.memory==m and not rec.motion_authorized,"recovery reset")
		var x={"s":0.0,"v":60.6,"a":0.3}
		var decision=P.command(m,rec.z,ob,60.0,0.0,0.4,wet,rec.alpha,c,0.0,true,true)
		var y=P.execute(x,m,rec.z,ob,60.0,0.0,decision,0.4,wet,rec.alpha,c,0.1,0.0,true,true)
		check(y.ok and m==P.initial() and y.memory!=m,"recovery corner and individual memory")
		var tamper=decision.duplicate(true); tamper.choice.next.dwell+=1.0
		var bad=P.execute(x,m,rec.z,ob,60.0,0.0,tamper,0.4,wet,rec.alpha,c,0.0,0.0,true,true)
		check(not bad.ok and bad.state==x and bad.memory==m,"tampered selector atomic veto")
		bad=P.execute(x,m,rec.z,ob,60.0,0.0,decision,0.4,wet,rec.alpha,c,0.11,0.0,true,true)
		check(not bad.ok and bad.state==x and bad.memory==m,"disturbance veto")
		var badob=ob.duplicate(true); badob.ev=0.0
		check(not P.recover(badob,c).ok and not P.command(m,rec.z,badob,60.0,0.0,0.4,wet,rec.alpha,c,0.0,true).ok,"understated observer")
		check(not P.command(m,rec.z,ob,60.0,0.0,0.3,wet,rec.alpha,c,0.0,true).ok,"unknown cadence")
		var invalid=m.duplicate(true); invalid.id=9
		check(not P.command(invalid,rec.z,ob,60.0,0.0,0.4,wet,rec.alpha,c,0.0,true).ok,"invalid memory")
		if wet==0.0: check(not P.command(m,rec.z,ob,60.0,0.0,0.4,1.0,rec.alpha,c,0.0,true).ok,"uncertified wet transition")
		# Independent start at every cardinal support and both nominal boundaries.
		for axis in [0,1]:
			for sign_v in [-1.0,1.0]:
				var vert=c.vertices[0]
				for vv in c.vertices:
					if sign_v*vv[axis]>sign_v*vert[axis]: vert=vv
				for edge in [-1.0,1.0]:
					var aa: float=c.common.lo+1e-7 if edge<0 else c.common.hi-1e-7
					var v: float=maxf(c.common.mv,c.common.mv-2.0*aa)+1e-7 if edge<0 else minf(120.0-c.common.mv,120.0-c.common.mv-2.0*aa)-1e-7
					var z=[v,aa]; var xx={"s":0.0,"v":v+vert[0],"a":aa+vert[1]}; var alpha=1.0; m=P.initial(); var prev=0.0
					for k in range(24):
						var h: float=A.HS[k%3]; var w: float=wet if k%2==0 else 0.0; var elapsed=2.0 if k%2==0 else 0.0
						var ev=0.2+0.1*elapsed+0.05*elapsed*elapsed; var ea=0.1+0.1*elapsed
						ob={"v":xx.v+edge*ev,"a":xx.a-edge*ea,"ev":ev,"ea":ea,"t":elapsed}
						decision=P.command(m,z,ob,60.0,0.0,h,w,alpha,c,prev,false,false)
						y=P.execute(xx,m,z,ob,60.0,0.0,decision,h,w,alpha,c,edge*A.W,prev,false,false)
						check(y.ok and not y.motion_authorized and not y.sporting_ready,"active switched boundary")
						if not y.ok: break
						var cmd=decision.cmd; var au=audit(xx,y,h,w,edge*A.W)
						stress.append({"floor":wet,"h":h,"wet":w,"x":xx,"z":z,"alpha":alpha,"obs":ob,"cmd":cmd,"y":y.state,"d":edge*A.W,"actual_j":y.actual_jerk,"compatible":au.splice_compatible,"r":60.0,"trend":0.0,"prev":prev,"changed":decision.choice.changed,"m":m,"choice":decision.choice,"next_memory":y.memory,"k":k,"axis":axis,"sign":sign_v,"edge":edge})
						xx=y.state; z=cmd.next_z; alpha=cmd.next_alpha; m=y.memory; prev=cmd.j
	check(stress.size()==384,"stress complete")
	var f=FileAccess.open(args[0],FileAccess.WRITE)
	if f==null: quit(2); return
	f.store_string(JSON.stringify({"split":"active_stress","checks":checks,"failures":failures,"certs":certs,"rows":rows,"trace":trace,"stress":stress},"",true,true)); f.close()
	print("E144_DIRECT_ACTIVE_STRESS_REPORT checks=",checks," failures=",failures," trajectories=",rows.size()," trace=",trace.size()," stress=",stress.size())
	if failures==0: print("REGIME_DIRECT_ACTIVE_STRESS_E144_PASS")
	quit(0 if failures==0 else 1)
