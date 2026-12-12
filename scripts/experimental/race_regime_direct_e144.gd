extends RefCounted
## Continuous two-input MPC, feasible incumbent, exact arm and terminal checks.
const Q=preload("res://scripts/experimental/race_regime_policy_e144.gd")
const S=preload("res://scripts/experimental/race_switching_tube_e143.gd")
const T=preload("res://scripts/experimental/race_invariant_tube_e141.gd")
static func initial() -> Dictionary: return Q.initial()
static func policy(id: int) -> Dictionary: return Q.policy(id)
static func recover(ob: Dictionary,c: Dictionary) -> Dictionary: return Q.recover(ob,c)
# Rows: weight, offset, coefficient u, coefficient u2. Double precision.
static func terms(z: Array,h: float,r1: float,r2: float,sp: float,fb: float,prev: float,terminal: bool) -> Array:
	var v: float=z[0]; var a: float=z[1]; var b: float=0.5*h*h
	var rows=[[h,v+h*a-r1,b,0.0],[0.15*h,a-sp,h,0.0],[0.03*h,0.0,1.0,0.0],[3.0,v+(h+1.0)*a-r2,b+h,0.5],[1.5,a-sp,h,1.0],[0.03,0.0,0.0,1.0],[3.0*h,-fb,1.0,0.0],[3.0,0.0,0.0,1.0],[1.0,-fb-prev,1.0,0.0],[1.0,0.0,-1.0,1.0]]
	if terminal:
		# Terminal speed after 2s zero-acceleration backup: v2+a2.
		rows.append([3.0,v+(h+2.0)*a-clampf(r2+2.0*sp,0.0,120.0),b+2.0*h,1.5])
		rows.append([2.0*h,-fb-prev,1.0,0.0])
	return rows
static func value(rows: Array,u: Array) -> float:
	var c=0.0
	for r in rows: c+=r[0]*pow(r[1]+r[2]*u[0]+r[3]*u[1],2)
	return c
static func feasible(z: Array,u: Array,h: float,arm: Dictionary,common: Dictionary) -> bool:
	if not T.nominal_arm(z[0],z[1],u[0],arm): return false
	var z1=T.propagate(z[0],z[1],u[0],h)
	if not T.viable(z1[0],z1[1],common) or not T.nominal_arm(z1[0],z1[1],u[1],common): return false
	var z2=T.propagate(z1[0],z1[1],u[1],1.0)
	return T.viable(z2[0],z2[1],common)
static func improve(z: Array,base: Array,d: Array,h: float,arm: Dictionary,common: Dictionary,rows: Array) -> Array:
	var den=0.0; var num=0.0
	for r in rows:
		var g: float=r[2]*d[0]+r[3]*d[1]
		den+=r[0]*g*g; num+=r[0]*g*(r[1]+r[2]*base[0]+r[3]*base[1])
	if den<=1e-24: return base
	var t: float=-num/den
	var cand=[base[0]+t*d[0],base[1]+t*d[1]]
	if not feasible(z,cand,h,arm,common):
		var lo=0.0; var hi=1.0
		for k in range(30):
			var f=(lo+hi)*0.5
			var trial=[base[0]+f*t*d[0],base[1]+f*t*d[1]]
			if feasible(z,trial,h,arm,common): lo=f
			else: hi=f
		cand=[base[0]+lo*t*d[0],base[1]+lo*t*d[1]]
	if feasible(z,cand,h,arm,common) and value(rows,cand)<value(rows,base)-1e-10: return cand
	return base
static func optimize(z: Array,base: Array,h: float,arm: Dictionary,common: Dictionary,rows: Array) -> Array:
	var aa=0.0; var ab=0.0; var bb=0.0; var ca=0.0; var cb=0.0
	for r in rows:
		aa+=r[0]*r[2]*r[2]; ab+=r[0]*r[2]*r[3]; bb+=r[0]*r[3]*r[3]; ca+=r[0]*r[1]*r[2]; cb+=r[0]*r[1]*r[3]
	var det=aa*bb-ab*ab
	if det<=0.0: return base
	var target=[(ab*cb-bb*ca)/det,(ab*ca-aa*cb)/det]
	var u=improve(z,base,[target[0]-base[0],target[1]-base[1]],h,arm,common,rows)
	for i in range(3):
		u=improve(z,u,[1.0,0.0],h,arm,common,rows)
		u=improve(z,u,[0.0,1.0],h,arm,common,rows)
	return u
static func command(m: Dictionary,z: Array,ob: Dictionary,r: float,trend: float,h: float,wet: float,alpha: float,c: Dictionary,prev: float,terminal: bool,backup: bool=false) -> Dictionary:
	var fail={"ok":false,"motion_authorized":false,"sporting_ready":false}
	if c.get("refined")!=true: return fail
	var gate=Q.decide(m,ob,r,h,wet,true)
	if gate.is_empty(): return fail
	var p=policy(1); var b=S.command(z,ob,r,trend,h,wet,alpha,c,p,prev,gate.changed,backup)
	if not b.ok: return fail
	var cmd=b.duplicate(true)
	if not backup:
		var cx=S.context(z,ob,h,wet,alpha,c,p)
		var fb: float=cx.fb
		var rows=terms(z,h,b.r1,b.r2,b.slope,fb,prev,terminal)
		var u=optimize(z,[b.u,b.u2],h,cx.arm,c.common,rows)
		cmd.u=u[0]; cmd.u2=u[1]; cmd.j=u[0]-fb; cmd.next_z=T.propagate(z[0],z[1],u[0],h)
		cmd.cost=value(rows,u); cmd.reason="direct_terminal" if terminal else "direct_nominal"
	var next={"id":1,"dwell":m.dwell+h if m.id==1 else h,"quiet":0.0 if gate.risk else m.quiet+h,"h":h,"wet":wet}
	return {"ok":true,"motion_authorized":false,"sporting_ready":false,"choice":{"id":1,"p":p,"next":next,"changed":gate.changed,"risk":gate.risk},"cmd":cmd}
static func execute(x: Dictionary,m: Dictionary,z: Array,ob: Dictionary,r: float,trend: float,decision: Dictionary,h: float,wet: float,alpha: float,c: Dictionary,d: float,prev: float,terminal: bool,backup: bool=false) -> Dictionary:
	var reject={"ok":false,"state":x.duplicate(true),"memory":m.duplicate(true),"motion_authorized":false,"sporting_ready":false}
	var expected=command(m,z,ob,r,trend,h,wet,alpha,c,prev,terminal,backup)
	if not expected.ok or decision!=expected: return reject
	var y=S.execute(x,z,ob,decision.cmd,h,wet,alpha,c,decision.choice.p,d)
	if not y.ok: return reject
	y["memory"]=decision.choice.next.duplicate(true)
	return y
