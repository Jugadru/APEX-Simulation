extends RefCounted
## Experimental selector. All modes share the E143 refined RPI, gains and backup.
const S=preload("res://scripts/experimental/race_switching_tube_e143.gd")
const A=preload("res://scripts/experimental/race_adaptive_tube_e142.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const DWELL=0.8
static func initial() -> Dictionary:
	return {"id":1,"dwell":0.0,"quiet":0.0,"h":0.0,"wet":-1.0}
static func valid_memory(m: Dictionary) -> bool:
	return m.get("id") is int and m.id in [0,1,2] and L._num(m.get("dwell")) and m.dwell>=0.0 and L._num(m.get("quiet")) and m.quiet>=0.0 and L._num(m.get("h")) and L._num(m.get("wet")) and ((m.h==0.0 and m.wet==-1.0 and m.dwell==0.0 and m.quiet==0.0 and m.id==1) or (A.HS.has(m.h) and m.wet in [0.0,1.0]))
static func policy(id: int) -> Dictionary:
	if id==0: return S.policy(true,true,2,0.1,0.05)
	if id==1: return S.policy(true,true,2,3.0,1.0)
	return S.policy(true,true,2,6.0,2.0)
# No privileged plant state, future reference, or scenario identity.
static func decide(m: Dictionary,ob: Dictionary,r: float,h: float,wet: float,hysteresis: bool) -> Dictionary:
	if not valid_memory(m) or not A.observation_contract(ob) or not A.HS.has(h) or wet not in [0.0,1.0] or not is_finite(r) or r<0.0 or r>120.0: return {}
	var changed: bool=m.h!=0.0 and (h!=m.h or wet!=m.wet)
	var risk: bool=changed or ob.t>0.4
	var e: float=absf(r-ob.v)
	var q: float=0.0 if risk else m.quiet
	var desired: int=1
	if not risk and (not hysteresis or q>=DWELL):
		if wet==0.0 and e>(1.3 if hysteresis and m.id==0 else 2.0): desired=0
		elif e<(1.0 if hysteresis and m.id==2 else 0.6): desired=2
	# Safety preference overrides performance dwell; no physical mode assumption.
	if hysteresis and not risk and m.dwell<DWELL: desired=m.id
	var next: Dictionary={"id":desired,"dwell":m.dwell+h if desired==m.id else h,"quiet":q+h if not risk else 0.0,"h":h,"wet":wet}
	return {"id":desired,"p":policy(desired),"next":next,"changed":changed,"risk":risk}
static func command(m: Dictionary,z: Array,ob: Dictionary,r: float,trend: float,h: float,wet: float,alpha: float,c: Dictionary,prev: float,hysteresis: bool,backup: bool=false) -> Dictionary:
	var fail={"ok":false,"motion_authorized":false,"sporting_ready":false}
	if c.get("refined")!=true: return fail
	var choice=decide(m,ob,r,h,wet,hysteresis)
	if choice.is_empty(): return fail
	var cmd=S.command(z,ob,r,trend,h,wet,alpha,c,choice.p,prev,choice.changed,backup)
	return {"ok":cmd.ok,"motion_authorized":false,"sporting_ready":false,"choice":choice,"cmd":cmd}
# Only publish the next memory on a successful physical transition.
static func execute(x: Dictionary,m: Dictionary,z: Array,ob: Dictionary,r: float,decision: Dictionary,h: float,wet: float,alpha: float,c: Dictionary,d: float,hysteresis: bool) -> Dictionary:
	var reject={"ok":false,"state":x.duplicate(true),"memory":m.duplicate(true),"motion_authorized":false,"sporting_ready":false}
	if c.get("refined")!=true or decision.get("ok")!=true: return reject
	var choice=decide(m,ob,r,h,wet,hysteresis)
	if choice.is_empty() or decision.get("choice")!=choice or not decision.get("cmd") is Dictionary: return reject
	var y=S.execute(x,z,ob,decision.cmd,h,wet,alpha,c,choice.p,d)
	if not y.ok: return reject
	y["memory"]=choice.next.duplicate(true)
	return y
static func recover(ob: Dictionary,c: Dictionary) -> Dictionary:
	if c.get("refined")!=true: return {"ok":false,"motion_authorized":false,"sporting_ready":false}
	var r=S.recover(ob,c)
	if r.ok: r["memory"]=initial()
	return r
