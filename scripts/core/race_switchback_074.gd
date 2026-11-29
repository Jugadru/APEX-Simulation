extends RefCounted
## 049: passive late-apex / cutback preparation. No pace, grip or pass event.
## Only the existing lateral and longitudinal solvers move the car.
const KEY := "switchback_074"
const L = preload("res://scripts/core/race_longitudinal_069.gd")
const Merge = preload("res://scripts/core/race_merge_traffic_0669174.gd")
const BODY := 6.4
const WIDTH := 2.95
const ATTACK := ["preparing","attacking","duel"]
const MAX_AGE := 8.0

static func corner_at(curve: Dictionary) -> Dictionary:
	var best: float=0.0
	var selected: Dictionary={}
	for c in curve.get("corners",[]):
		var delta: float=fposmod(float(curve.progress)-float(c.apex)+0.5,1.0)-0.5
		var span: float=float(c.get("brake_bins",6.0)) if delta<0.0 else float(c.get("exit_bins",6.0))
		var weight: float=float(c.severity)*maxf(0.0,1.0-absf(delta)*256.0/maxf(1.0,span))
		if weight>best:
			best=weight
			selected={"apex":float(c.apex),"direction":signf(float(c.get("direction",0.0))),"delta":delta,"weight":weight}
	return selected

static func safe_corridor(car: Dictionary, rival: Dictionary, order: Array, goal: float, length: float, lap_m: float, wet: float) -> bool:
	var lane: float=float(car.race_lane)
	var own_speed: float=float(car.get(L.KEY,-1.0))
	if own_speed<0.0 or lap_m<=300.0: return false
	var horizon: float=absf(goal-lane)/maxf(0.5,1.0-0.25*wet)+0.6
	var reserve: float=BODY+2.0+3.0*wet
	for other in order:
		if int(other.id)==int(car.id): continue
		var other_lane: float=float(other.race_lane)
		if other_lane<minf(lane,goal)-WIDTH or other_lane>maxf(lane,goal)+WIDTH: continue
		var gap: float=Merge.relative_gap(float(car.progress),float(other.progress),length)
		var speed: float=float(other.get(L.KEY,-1.0))
		if speed<0.0:
			if absf(gap)<38.0: return false
			continue
		var future: float=gap+(speed-own_speed)*length/lap_m*horizon
		if gap*future<=0.0 or minf(absf(gap),absf(future))<reserve: return false
		if int(other.id)==int(rival.id) and minf(gap,future)<reserve: return false
	return true

static func decide(car: Dictionary, rival: Dictionary, intent: Dictionary, metric: Dictionary, order: Array, limit: float, narrow: bool, paired: bool, length: float, lap_m: float, weather: Dictionary, dt: float) -> Dictionary:
	var old: Dictionary=car.get(KEY,{})
	var wet: float=clampf(float(weather.get("wetness_factor",0.0)),0.0,1.0)
	if rival.is_empty() or paired or narrow or wet>=0.65 or limit<WIDTH*0.5+0.1: return {}
	if str(intent.state) in ATTACK or int(intent.defending)>=0 or intent.has("traffic_yield_to") or str(intent.get("defense_origin",""))=="blue_flag" or bool(metric.get("driver_error_suppress",false)) or float(car.get("combat_cooldown",0.0))>0.0: return {}
	if int(rival.get("id",-1))!=int(intent.target): return {}
	var curve: Dictionary=metric.get(L.KEY,{})
	if curve.is_empty(): return {}
	var corner: Dictionary=corner_at(curve)
	if corner.is_empty(): return {}
	var direction: float=float(corner.direction)
	if absf(direction)<0.5: return {}
	var gap: float=Merge.relative_gap(float(car.progress),float(rival.progress),length)
	if gap<BODY+2.0+3.0*wet or gap>30.0: return {}
	var lane: float=float(car.race_lane)
	var other_lane: float=float(rival.race_lane)
	var skill: float=float(car.get("skill",80.0))
	var awareness: float=float(car.get("spatial_awareness",80.0))
	if skill<65.0+12.0*wet or awareness<65.0+12.0*wet: return {}
	var same: bool=int(old.get("rival",-1))==int(rival.id) and is_equal_approx(float(old.get("apex",-1.0)),float(corner.apex))
	var age: float=float(old.get("age_s",0.0))+dt if same else dt
	if age>MAX_AGE: return {}
	# On entry, observe defender inside and remain on the outside rather than
	# changing direction during overlap. The actual move is only on exit.
	if not same:
		if float(corner.delta)>0.0 or direction*lane>=-0.35 or direction*other_lane<=0.35: return {}
		return {"rival":int(rival.id),"apex":float(corner.apex),"direction":direction,"age_s":age,"phase":"ARMED","entry_lane":lane,"defender_entry_lane":other_lane,"goal":lane,"actual_step":0.0}
	var state: Dictionary=old.duplicate()
	state.age_s=age
	state.actual_step=0.0
	if str(old.phase)=="ARMED" and float(corner.delta)<=0.0: return state
	var goal: float=direction*limit
	# Defender must actually have opened the inside exit, not just intended to.
	if float(corner.delta)<=0.0 or float(curve.get("ahead_load",1.0))>float(curve.get("load",0.0))+0.04 or direction*other_lane>=-0.35 or absf(goal-other_lane)<WIDTH+0.1: return {}
	if not safe_corridor(car,rival,order,goal,length,lap_m,wet): return {}
	state.phase="READY" if absf(goal-lane)<0.08 else "CROSS"
	state.goal=goal
	return state

static func plan(order: Array, intents: Dictionary, metrics: Dictionary, here: Dictionary, ahead: Dictionary, narrowing: Dictionary, pairs: Dictionary, length: float, lap_m: float, weather: Dictionary, dt: float) -> Dictionary:
	var plans: Dictionary={}
	var by_id: Dictionary={}
	for c in order: by_id[int(c.id)]=c
	for c in order:
		var id: int=int(c.id)
		var intent: Dictionary=intents[id]
		var target: int=int(intent.target)
		if not by_id.has(target): continue
		var p: Dictionary=decide(c,by_id[target],intent,metrics[id],order,minf(float(here[id]),float(ahead[id])),bool(narrowing.get(id,false)),pairs.has(id),length,lap_m,weather,dt)
		if not p.is_empty(): plans[id]=p
	return plans

static func apply(plans: Dictionary, intents: Dictionary, dt: float, weather: Dictionary) -> void:
	var wet: float=clampf(float(weather.get("wetness_factor",0.0)),0.0,1.0)
	for id in plans:
		var p: Dictionary=plans[id]
		if str(p.phase)!="CROSS" and str(p.phase)!="READY": continue
		var a: Dictionary=intents[id]
		var memory: Dictionary=a.get("independent_memory",{})
		if memory.is_empty(): continue
		var lane: float=float(a.lane)
		var goal: float=float(p.goal)
		var rate: float=1.0*(1.0-0.25*wet)
		var error: float=goal-lane
		var velocity: float=move_toward(float(memory.get("velocity",0.0)),clampf(error/maxf(dt,0.45),-rate,rate),1.4*dt)
		var step: float=clampf(velocity*dt,minf(0.0,error),maxf(0.0,error))
		memory.mode="SWITCHBACK_EXIT"
		memory.aim=goal
		memory.wanted=lane+step
		memory.velocity=velocity
		a.goal=goal

static func settle(car: Dictionary, plans: Dictionary, result: Dictionary) -> Dictionary:
	var id: int=int(car.id)
	if not plans.has(id): return {}
	var p: Dictionary=plans[id].duplicate()
	var lane: float=float(result[id].states.race_lane)
	p.actual_step=lane-float(car.race_lane)
	if str(p.phase)=="CROSS" and absf(lane-float(p.goal))<0.08: p.phase="READY"
	return p
