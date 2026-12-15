extends RefCounted
## Explicit immutable scheduling contract supplied by the caller at segment start.
## 0 means variable cadence; .2/.4/1 mean declared constant cadence.
## No scenario label or lookahead; mismatch is an atomic veto.
const D=preload("res://scripts/experimental/race_regime_direct_e144.gd")
const Q=preload("res://scripts/experimental/race_regime_policy_e144.gd")
const S=preload("res://scripts/experimental/race_switching_tube_e143.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
static func initial() -> Dictionary: return Q.initial()
static func policy(id: int) -> Dictionary: return Q.policy(id)
static func valid_schedule(c: Dictionary) -> bool:
	return L._num(c.get("cadence_contract")) and c.cadence_contract in [0.0,0.2,0.4,1.0]
static func recover(ob: Dictionary,c: Dictionary) -> Dictionary:
	if not valid_schedule(c): return {"ok":false,"motion_authorized":false,"sporting_ready":false}
	return Q.recover(ob,c)
static func command(m: Dictionary,z: Array,ob: Dictionary,r: float,trend: float,h: float,wet: float,alpha: float,c: Dictionary,prev: float,_terminal: bool,backup: bool=false) -> Dictionary:
	var fail={"ok":false,"motion_authorized":false,"sporting_ready":false}
	if c.get("refined")!=true or not valid_schedule(c): return fail
	var schedule: float=c.cadence_contract
	if schedule!=0.0 and (h!=schedule or (m.get("h",0.0)!=0.0 and m.get("h")!=schedule)): return fail
	if backup or (c.wet_floor==0.0 and schedule in [0.2,0.4]): return D.command(m,z,ob,r,trend,h,wet,alpha,c,prev,false,backup)
	var gate=Q.decide(m,ob,r,h,wet,true)
	if gate.is_empty(): return fail
	var p=policy(1); var b=S.command(z,ob,r,trend,h,wet,alpha,c,p,prev,gate.changed)
	if not b.ok: return fail
	var next={"id":1,"dwell":m.dwell+h if m.id==1 else h,"quiet":0.0 if gate.risk else m.quiet+h,"h":h,"wet":wet}
	return {"ok":true,"motion_authorized":false,"sporting_ready":false,"choice":{"id":1,"p":p,"next":next,"changed":gate.changed,"risk":gate.risk},"cmd":b}
static func execute(x: Dictionary,m: Dictionary,z: Array,ob: Dictionary,r: float,trend: float,decision: Dictionary,h: float,wet: float,alpha: float,c: Dictionary,d: float,prev: float,terminal: bool,backup: bool=false) -> Dictionary:
	var reject={"ok":false,"state":x.duplicate(true),"memory":m.duplicate(true),"motion_authorized":false,"sporting_ready":false}
	var expected=command(m,z,ob,r,trend,h,wet,alpha,c,prev,terminal,backup)
	if not expected.ok or decision!=expected: return reject
	var y=S.execute(x,z,ob,decision.cmd,h,wet,alpha,c,decision.choice.p,d)
	if not y.ok: return reject
	y["memory"]=decision.choice.next.duplicate(true)
	return y
