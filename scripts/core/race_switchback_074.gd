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
const RELEASE_S := 1.2
const MIN_OPENING := 0.25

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

# Memory may observe a temporary obstruction without commanding motion.
# All actual crossing requests still pass the original full-corridor forecast.
static func waiting(state: Dictionary, reason: String) -> Dictionary:
	var p: Dictionary=state.duplicate()
	p.phase="WAIT_EXIT"
	p.reason=reason
	p.actual_step=0.0
	p.requested_step=0.0
	return p

static func decide(car: Dictionary, rival: Dictionary, intent: Dictionary, metric: Dictionary, order: Array, limit: float, narrow: bool, paired: bool, length: float, lap_m: float, weather: Dictionary, dt: float) -> Dictionary:
	var old: Dictionary=car.get(KEY,{})
	var wet: float=clampf(float(weather.get("wetness_factor",0.0)),0.0,1.0)
	if rival.is_empty() or paired or narrow or wet>=0.65 or limit<WIDTH*0.5+0.1: return {}
	if str(intent.state) in ATTACK or int(intent.defending)>=0 or intent.has("traffic_yield_to") or str(intent.get("defense_origin",""))=="blue_flag" or bool(metric.get("driver_error_suppress",false)) or float(car.get("combat_cooldown",0.0))>0.0: return {}
	if int(rival.get("id",-1))!=int(intent.target): return {}
	var curve: Dictionary=metric.get(L.KEY,{})
	if curve.is_empty(): return {}
	var corner: Dictionary=corner_at(curve)
	var same_rival: bool=int(old.get("rival",-1))==int(rival.id)
	var direction: float=float(corner.get("direction",0.0))
	var same: bool=same_rival and is_equal_approx(float(old.get("apex",-1.0)),float(corner.get("apex",-2.0)))
	# Keep the observed corner briefly past its profile window, but never
	# carry an opportunity into an opposing active corner.
	var tail: float=0.0
	if same_rival and corner.is_empty():
		tail=float(old.get("tail_s",0.0))+dt
		if tail<=RELEASE_S and float(old.get("last_delta",-1.0))>0.0:
			same=true
			direction=float(old.direction)
			corner={"apex":float(old.apex),"direction":direction,"delta":float(old.last_delta)}
	if corner.is_empty() or absf(direction)<0.5: return {}
	var gap: float=Merge.relative_gap(float(car.progress),float(rival.progress),length)
	if gap<BODY+2.0+3.0*wet or gap>30.0: return {}
	var lane: float=float(car.race_lane)
	var other_lane: float=float(rival.race_lane)
	var skill: float=float(car.get("skill",80.0))
	var awareness: float=float(car.get("spatial_awareness",80.0))
	if skill<65.0+12.0*wet or awareness<65.0+12.0*wet: return {}
	var age: float=float(old.get("age_s",0.0))+dt if same else dt
	if age>MAX_AGE: return {}
	if not same:
		if float(corner.delta)>0.0 or direction*lane>=-0.35 or direction*other_lane<=0.35: return {}
		return {"rival":int(rival.id),"apex":float(corner.apex),"direction":direction,"age_s":age,"phase":"ARMED","entry_lane":lane,"defender_entry_lane":other_lane,"goal":lane,"actual_step":0.0,"requested_step":0.0,"reason":"entry_observed","last_delta":float(corner.delta),"tail_s":0.0}
	var state: Dictionary=old.duplicate()
	state.age_s=age
	state.actual_step=0.0
	state.requested_step=0.0
	state.last_delta=float(corner.delta)
	state.tail_s=tail
	if float(corner.delta)<=0.0:
		state.phase="ARMED"
		state.reason="await_apex"
		state.goal=clampf(float(state.entry_lane),-limit,limit)
		return state
	if float(curve.get("ahead_load",1.0))>float(curve.get("load",0.0))+0.04:
		return waiting(state,"load_rising")
	# Observe the defender moving away from its entry line. It need not
	# cross the centreline: a cutback crosses BEHIND a longitudinally
	# clear car. Full lateral separation is only necessary for overlap.
	# No attack commitment is generated here.
	var opening: float=direction*(float(state.defender_entry_lane)-other_lane)
	var goal: float=direction*limit
	if opening<MIN_OPENING:
		return waiting(state,"defender_not_open")
	if absf(goal-lane)<0.08:
		state.phase="READY"
		state.reason="line_reached"
		state.goal=goal
		return state
	if not safe_corridor(car,rival,order,goal,length,lap_m,wet):
		return waiting(state,"forecast_blocked")
	state.phase="CROSS"
	state.reason="exit_open"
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
		if str(p.phase) not in ["ARMED","CROSS","READY"]: continue
		var a: Dictionary=intents[id]
		var memory: Dictionary=a.get("independent_memory",{})
		if memory.is_empty(): continue
		var lane: float=float(a.lane)
		var goal: float=float(p.goal)
		var rate: float=1.0*(1.0-0.25*wet)
		var error: float=goal-lane
		var velocity: float=move_toward(float(memory.get("velocity",0.0)),clampf(error/maxf(dt,0.45),-rate,rate),1.4*dt)
		var step: float=clampf(velocity*dt,minf(0.0,error),maxf(0.0,error))
		p.requested_step=step
		p.baseline_wanted=float(memory.get("wanted",lane))
		p.requested_wanted=lane+step
		memory.mode="SWITCHBACK_ENTRY" if str(p.phase)=="ARMED" else "SWITCHBACK_EXIT"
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
	p.effective_cross= str(p.phase)=="CROSS" and p.has("requested_wanted") and absf(float(p.requested_wanted)-float(p.baseline_wanted))>0.000001 and float(p.actual_step)*float(p.direction)>0.000001 and absf(lane-float(p.requested_wanted))<0.000001
	if str(p.phase)=="CROSS" and absf(lane-float(p.goal))<0.08: p.phase="READY"
	return p
