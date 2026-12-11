extends RefCounted
## E144 second revision: continuous objective weights and nominal two-step filter.
const Q=preload("res://scripts/experimental/race_regime_policy_e144.gd")
const S=preload("res://scripts/experimental/race_switching_tube_e143.gd")
const A=preload("res://scripts/experimental/race_adaptive_tube_e142.gd")
static func initial() -> Dictionary: return Q.initial()
static func policy(id: int) -> Dictionary: return Q.policy(id)
# Difference of squared affine functions with identical uncertain offset is affine.
static func dominates(a: Dictionary,b: Dictionary,ob: Dictionary,r: float,h: float,prev: float) -> bool:
	var j: float=a.j; var jb: float=b.j
	var center: float=ob.v+h*ob.a-r
	var rad: float=ob.ev+h*ob.ea+0.5*h*h*A.W
	var diff: Array=[]
	for e in [-rad,rad]: diff.append(pow(center+e+0.5*h*h*j,2)-pow(center+e+0.5*h*h*jb,2))
	for d in [-A.W,A.W]: diff.append(pow(j+d,2)-pow(jb+d,2))
	diff.append(pow(j-prev,2)-pow(jb-prev,2))
	var strict=false
	for v in diff:
		if v>0.0: return false
		if v < -1e-10: strict=true
	return strict
# Continuous weights derived only from the current observation/reference.
static func adaptive_policy(id: int,ob: Dictionary,r: float) -> Dictionary:
	var w: float=clampf(absf(r-ob.v)/6.0,0.0,1.0)
	if id==0: return S.policy(true,true,2,3.0-1.5*w,1.0-0.5*w)
	if id==2: return S.policy(true,true,2,3.0+3.0*(1.0-w),1.0+(1.0-w))
	return policy(1)
# Additional nominal look-ahead, not a robust guarantee for the second move.
static func horizon_ok(a: Dictionary,b: Dictionary) -> bool:
	var va: float=a.next_z[0]+a.next_z[1]+0.5*a.u2
	var vb: float=b.next_z[0]+b.next_z[1]+0.5*b.u2
	return absf(va-a.r2)<=absf(vb-b.r2) and absf(a.u2)<=absf(b.u2) and absf(a.u2-a.u)<=absf(b.u2-b.u)
static func command(m: Dictionary,z: Array,ob: Dictionary,r: float,trend: float,h: float,wet: float,alpha: float,c: Dictionary,prev: float,hysteresis: bool,backup: bool=false) -> Dictionary:
	var fail={"ok":false,"motion_authorized":false,"sporting_ready":false}
	if c.get("refined")!=true: return fail
	var gate=Q.decide(m,ob,r,h,wet,hysteresis)
	if gate.is_empty(): return fail
	var b=S.command(z,ob,r,trend,h,wet,alpha,c,policy(1),prev,gate.changed,backup)
	if not b.ok: return fail
	var id=1; var cmd=b
	if not backup and not gate.risk and (not hysteresis or (m.quiet>=Q.DWELL and m.dwell>=Q.DWELL)):
		for alt in [0,2]:
			var cand=S.command(z,ob,r,trend,h,wet,alpha,c,adaptive_policy(alt,ob,r),prev,gate.changed)
			if cand.ok and dominates(cand,b,ob,r,h,prev) and horizon_ok(cand,b) and (id==1 or (dominates(cand,cmd,ob,r,h,prev) and horizon_ok(cand,cmd))):
				id=alt; cmd=cand
	var next={"id":id,"dwell":m.dwell+h if id==m.id else h,"quiet":0.0 if gate.risk else m.quiet+h,"h":h,"wet":wet}
	return {"ok":true,"motion_authorized":false,"sporting_ready":false,"choice":{"id":id,"p":adaptive_policy(id,ob,r),"next":next,"changed":gate.changed,"risk":gate.risk},"cmd":cmd}
static func execute(x: Dictionary,m: Dictionary,z: Array,ob: Dictionary,r: float,trend: float,decision: Dictionary,h: float,wet: float,alpha: float,c: Dictionary,d: float,prev: float,hysteresis: bool,backup: bool=false) -> Dictionary:
	var reject={"ok":false,"state":x.duplicate(true),"memory":m.duplicate(true),"motion_authorized":false,"sporting_ready":false}
	var expected=command(m,z,ob,r,trend,h,wet,alpha,c,prev,hysteresis,backup)
	if not expected.ok or decision!=expected: return reject
	var y=S.execute(x,z,ob,decision.cmd,h,wet,alpha,c,decision.choice.p,d)
	if not y.ok: return reject
	y["memory"]=decision.choice.next.duplicate(true)
	return y
static func recover(ob: Dictionary,c: Dictionary) -> Dictionary: return Q.recover(ob,c)
