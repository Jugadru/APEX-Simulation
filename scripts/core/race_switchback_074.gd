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
const EXIT_MEMORY_S := 3.0
const MIN_CLOSING_MPS := 0.30
const MAX_OBSERVED_ADVANTAGE_S := 0.75
const HANDOFF_MAX_S := 8.0

static func steering_rate(wet: float) -> float:
	return 1.8*(1.0-0.20*wet)

# A usable exit must fit a full body-width corridor beside the actual rival.
# Return INF rather than invent space or drive toward a permanently blocked edge.
static func exit_goal(direction: float, rival_lane: float, limit: float, wet: float) -> float:
	var goal: float=direction*limit
	return goal if direction*(goal-rival_lane)>=WIDTH+0.1+0.08*wet else INF

static func crossing_velocity(prior: float, error: float, dt: float, wet: float) -> float:
	var rate: float=steering_rate(wet)
	return clampf(move_toward(prior,clampf(error/maxf(dt,0.45),-rate,rate),2.4*dt),-rate,rate)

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

# REV5-A: time-indexed rival occupancy. Do not require longitudinal
# clearance AFTER the whole swept substep is in the distinct exit corridor.
# Constant longitudinal observations and adverse observed lateral drift
# are a forecast only. The existing swept solver remains authoritative.
# Third-car forecasts retain the previous conservative full-horizon veto.
static func rival_sweep_clear(car: Dictionary, rival: Dictionary, goal: float, length: float, lap_m: float, wet: float, horizon: float) -> bool:
	var lane: float=float(car.race_lane)
	var rival_lane: float=float(rival.race_lane)
	var side: float=signf(goal-rival_lane)
	if side==0.0: return false
	var lateral_reserve: float=WIDTH+0.1+0.08*wet
	var reserve: float=BODY+2.0+3.0*wet
	var gap: float=Merge.relative_gap(float(car.progress),float(rival.progress),length)
	var own_speed: float=float(car.get(L.KEY,-1.0))
	var rival_speed: float=float(rival.get(L.KEY,-1.0))
	if own_speed<0.0 or rival_speed<0.0 or gap<=0.0 or lap_m<=300.0: return false
	var closing: float=(rival_speed-own_speed)*length/lap_m
	var rate: float=steering_rate(wet)
	var velocity: float=float(car.get("racecraft_memory",{}).get("velocity",0.0))
	# Never rely on the rival continuing to move away; forecast only adverse drift.
	var drift: float=side*clampf(side*float(rival.get("racecraft_memory",{}).get("velocity",0.0)),0.0,rate)
	var elapsed: float=0.0
	while elapsed<horizon-0.000001:
		var step_dt: float=minf(0.2,horizon-elapsed)
		var error: float=goal-lane
		velocity=crossing_velocity(velocity,error,step_dt,wet)
		var next_lane: float=lane+clampf(velocity*step_dt,minf(0.0,error),maxf(0.0,error))
		var next_rival: float=rival_lane+drift*step_dt
		var next_gap: float=gap+closing*step_dt
		# Independent only if the entire swept substep is separated, not
		# merely its final sample. Crossing behind still needs full reserve.
		var separated: bool=side*(minf(lane,next_lane)-maxf(rival_lane,next_rival))>=lateral_reserve if side>0.0 else side*(maxf(lane,next_lane)-minf(rival_lane,next_rival))>=lateral_reserve
		if not separated and minf(gap,next_gap)<reserve: return false
		lane=next_lane
		rival_lane=next_rival
		gap=next_gap
		elapsed+=step_dt
	return side*(lane-rival_lane)>=lateral_reserve

static func safe_corridor(car: Dictionary, rival: Dictionary, order: Array, goal: float, length: float, lap_m: float, wet: float, _clear_rival: bool=false) -> bool:
	var lane: float=float(car.race_lane)
	var own_speed: float=float(car.get(L.KEY,-1.0))
	if own_speed<0.0 or lap_m<=300.0: return false
	var rate: float=steering_rate(wet)
	var prior_velocity: float=float(car.get("racecraft_memory",{}).get("velocity",0.0))
	var horizon: float=absf(goal-lane)/rate+(rate+maxf(0.0,-signf(goal-lane)*prior_velocity))/2.4+0.6 if absf(goal-lane)>0.000001 else 0.6
	var reserve: float=BODY+2.0+3.0*wet
	for other in order:
		if int(other.id)==int(car.id): continue
		var other_lane: float=float(other.race_lane)
		if int(other.id)==int(rival.id):
			if not rival_sweep_clear(car,rival,goal,length,lap_m,wet,horizon): return false
			continue
		if other_lane<minf(lane,goal)-WIDTH or other_lane>maxf(lane,goal)+WIDTH: continue
		var gap: float=Merge.relative_gap(float(car.progress),float(other.progress),length)
		var speed: float=float(other.get(L.KEY,-1.0))
		if speed<0.0:
			if absf(gap)<38.0: return false
			continue
		var future: float=gap+(speed-own_speed)*length/lap_m*horizon
		if gap*future<=0.0 or minf(absf(gap),absf(future))<reserve: return false
	return true

# Use actual settled SI velocities ONLY for a transient decision on a
# physically established cutback exit. Never modify target pace, forces,
# thresholds, attack charge directly, or any existing safety veto.
static func no_exit_evidence(nominal: float, diagnostic: Dictionary, reason: String) -> float:
	if not diagnostic.is_empty(): diagnostic["exit_evidence_reason"]=reason
	return nominal

static func exit_advantage(car: Dictionary, rival: Dictionary, metric: Dictionary, gap: float, limit: float, narrow: bool, order: Array, length: float, lap_m: float, weather: Dictionary, nominal: float, diagnostic: Dictionary = {}) -> float:
	var p: Dictionary=car.get(KEY,{})
	var wet: float=clampf(float(weather.get("wetness_factor",0.0)),0.0,1.0)
	var established: bool=str(p.get("phase",""))=="HANDOFF" and str(car.get("combat_state","")) in ATTACK and int(car.get("combat_target_id",-1))==int(rival.id)
	if not bool(p.get("center_crossed",false)) or int(p.get("rival",-1))!=int(rival.id): return no_exit_evidence(nominal,diagnostic,"no_same_rival_center")
	if established:
		if float(p.get("handoff_age_s",INF))>=HANDOFF_MAX_S or float(p.get("age_s",INF))>=MAX_AGE-0.000001: return no_exit_evidence(nominal,diagnostic,"handoff_expired")
	else:
		if float(p.get("exit_age_s",INF))>EXIT_MEMORY_S or float(p.get("age_s",INF))>MAX_AGE: return no_exit_evidence(nominal,diagnostic,"exit_memory_expired")
	if narrow or wet>=0.65 or gap<=0.0 or gap>30.0 or lap_m<=300.0 or bool(metric.get("driver_error_suppress",false)): return no_exit_evidence(nominal,diagnostic,"weather_geometry_gap_or_error")
	if float(car.get("combat_cooldown",0.0))>0.0: return no_exit_evidence(nominal,diagnostic,"cooldown")
	var lane: float=float(car.race_lane)
	var direction: float=float(p.direction)
	var other_lane: float=float(rival.race_lane)
	if direction*lane<=0.0 or absf(lane)>limit: return no_exit_evidence(nominal,diagnostic,"lane_or_side")
	if float(car.progress)>=float(rival.progress) or float(rival.progress)-float(car.progress)>0.5: return no_exit_evidence(nominal,diagnostic,"not_forward_same_lap")
	var goal: float=exit_goal(direction,other_lane,limit,wet)
	if is_inf(goal): return no_exit_evidence(nominal,diagnostic,"no_full_exit_corridor")
	var separated: bool=direction*(lane-other_lane)>=WIDTH+0.1+0.08*wet
	if not separated and gap<BODY+2.0+3.0*wet: return no_exit_evidence(nominal,diagnostic,"rear_reserve")
	var curve: Dictionary=metric.get(L.KEY,{})
	if curve.is_empty(): return no_exit_evidence(nominal,diagnostic,"no_curve")
	if not established:
		if float(curve.get("ahead_load",1.0))>float(curve.get("load",0.0))+0.04: return no_exit_evidence(nominal,diagnostic,"load_rising")
		var corner: Dictionary=corner_at(curve)
		if not corner.is_empty() and not is_equal_approx(float(corner.apex),float(p.apex)): return no_exit_evidence(nominal,diagnostic,"different_apex")
	if not safe_corridor(car,rival,order,lane if separated else goal,length,lap_m,wet,separated): return no_exit_evidence(nominal,diagnostic,"forecast_blocked")
	var own: float=float(car.get(L.KEY,0.0))
	var other: float=float(rival.get(L.KEY,0.0))
	if other<10.0 or own-other<MIN_CLOSING_MPS: return no_exit_evidence(nominal,diagnostic,"no_observed_closing")
	var observed: float=clampf(lap_m/other-lap_m/own,0.0,MAX_OBSERVED_ADVANTAGE_S)
	if not diagnostic.is_empty(): diagnostic["exit_evidence_reason"]="observed_closing"
	return maxf(nominal,observed)

# Store only a commitment actually accepted by the existing tactical pipeline.
# No handoff may change a rival, reverse sides, or resurrect a cancelled attack.
static func handoff(car: Dictionary, intent: Dictionary, dt: float) -> Dictionary:
	var old: Dictionary=car.get(KEY,{})
	if not bool(old.get("center_crossed",false)) or int(old.get("rival",-1))!=int(intent.target) or not str(intent.state) in ATTACK: return {}
	if float(old.direction)*float(intent.goal)<=0.0: return {}
	var already: bool=str(old.get("phase",""))=="HANDOFF"
	if not already and (float(old.get("exit_age_s",INF))>EXIT_MEMORY_S or float(old.get("age_s",INF))>MAX_AGE): return {}
	var age: float=float(old.get("handoff_age_s",0.0))+dt if already else dt
	var total_age: float=float(old.get("age_s",INF))+dt
	# The accepted ordinary attack may continue under its own controller;
	# the switchback observation cannot outlive its original total budget.
	if age>HANDOFF_MAX_S or total_age>MAX_AGE+0.000001: return {}
	var p: Dictionary=old.duplicate()
	p.phase="HANDOFF"
	p.reason="ordinary_attack_accepted"
	p.handoff_age_s=age
	# Wall-clock age must keep running during an accepted attack, so a
	# cancellation cannot reopen a stale cutback observation.
	p.age_s=total_age
	p.exit_age_s=float(old.get("exit_age_s",0.0))+dt
	p.effective_cross=false
	p.actual_step=0.0
	p.requested_step=0.0
	p.erase("requested_wanted")
	p.erase("baseline_wanted")
	return p

# Memory may observe a temporary obstruction without commanding motion.
# All actual crossing requests still require the rear reserve and forecast.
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
		if tail<=(EXIT_MEMORY_S if bool(old.get("center_crossed",false)) else RELEASE_S) and float(old.get("last_delta",-1.0))>0.0:
			same=true
			direction=float(old.direction)
			corner={"apex":float(old.apex),"direction":direction,"delta":float(old.last_delta)}
	if corner.is_empty() or absf(direction)<0.5: return {}
	var gap: float=Merge.relative_gap(float(car.progress),float(rival.progress),length)
	if gap<=0.0 or gap>30.0 or float(rival.progress)<=float(car.progress) or float(rival.progress)-float(car.progress)>0.5: return {}
	var rear_reserve: float=BODY+2.0+3.0*wet
	var exit_observed: bool=same and bool(old.get("center_crossed",false))
	if gap<rear_reserve and not exit_observed: return {}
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
	state.exit_age_s=float(old.get("exit_age_s",0.0))+dt if bool(old.get("center_crossed",false)) else 0.0
	# After the real center crossing, retain the exit objective while the
	# same corner/straight and the bounded observation window remain valid.
	# Once lateral clearance exists, stop steering toward the extreme edge.
	# A normal committed attack takes over earlier in RaceSpace.
	if bool(state.get("center_crossed",false)):
		if float(state.exit_age_s)>EXIT_MEMORY_S or direction*lane<=0.0 or float(corner.delta)<=0.0: return {}
		if float(curve.get("ahead_load",1.0))>float(curve.get("load",0.0))+0.04: return waiting(state,"load_rising")
		if direction*(lane-other_lane)>=WIDTH+0.1+0.08*wet and absf(lane)<=limit and safe_corridor(car,rival,order,lane,length,lap_m,wet,true):
			state.phase="EXIT_HOLD"
			state.reason="clear_exit_corridor"
			state.goal=lane
			return state
		# A short rear gap invalidates a new crossing, not the fact that
		# this driver already crossed behind this same rival. Observe only.
		if gap<rear_reserve: return waiting(state,"rear_reserve_wait")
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
	var goal: float=exit_goal(direction,other_lane,limit,wet)
	if opening<MIN_OPENING:
		return waiting(state,"defender_not_open")
	if is_inf(goal): return waiting(state,"no_full_exit_corridor")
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
	# Forecast and execution must start at the same physically settled
	# lateral velocity, not the already advanced or reset baseline intent.
	state["sweep_start_velocity"]=float(car.get("racecraft_memory",{}).get("velocity",0.0))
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
		var p: Dictionary={}
		if not bool(narrowing.get(id,false)) and not bool(narrowing.get(target,false)) and float(weather.get("wetness_factor",0.0))<0.65 and not bool(metrics[id].get("driver_error_suppress",false)) and not intent.has("traffic_yield_to") and str(intent.get("defense_origin",""))!="blue_flag":
			p=handoff(c,intent,dt)
		if p.is_empty():
			p=decide(c,by_id[target],intent,metrics[id],order,minf(float(here[id]),float(ahead[id])),bool(narrowing.get(id,false)),pairs.has(id),length,lap_m,weather,dt)
		if not p.is_empty(): plans[id]=p
	return plans

static func apply(plans: Dictionary, intents: Dictionary, dt: float, weather: Dictionary) -> void:
	var wet: float=clampf(float(weather.get("wetness_factor",0.0)),0.0,1.0)
	for id in plans:
		var p: Dictionary=plans[id]
		if str(p.phase) not in ["ARMED","CROSS","READY","EXIT_HOLD"]: continue
		var a: Dictionary=intents[id]
		var memory: Dictionary=a.get("independent_memory",{})
		if memory.is_empty(): continue
		var lane: float=float(a.lane)
		var goal: float=float(p.goal)
		var rate: float=steering_rate(wet) if str(p.phase)=="CROSS" else 1.0*(1.0-0.25*wet)
		var error: float=goal-lane
		var accel: float=2.4 if str(p.phase)=="CROSS" else 1.4
		var velocity: float=crossing_velocity(float(p.get("sweep_start_velocity",0.0)),error,dt,wet) if str(p.phase)=="CROSS" else clampf(move_toward(float(memory.get("velocity",0.0)),clampf(error/maxf(dt,0.45),-rate,rate),accel*dt),-rate,rate)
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
	# A transient plan input is not sporting memory; the solver's actual
	# displacement is already recorded in racecraft_memory.velocity.
	p.erase("sweep_start_velocity")
	var lane: float=float(result[id].states.race_lane)
	p.actual_step=lane-float(car.race_lane)
	p.effective_cross= str(p.phase)=="CROSS" and p.has("requested_wanted") and absf(float(p.requested_wanted)-float(p.baseline_wanted))>0.000001 and float(p.actual_step)*float(p.direction)>0.000001 and absf(lane-float(p.requested_wanted))<0.000001
	if bool(p.effective_cross) and float(p.direction)*float(car.race_lane)<=0.0 and float(p.direction)*lane>0.0:
		p.center_crossed=true
		p.exit_age_s=0.0
	if str(p.phase)=="CROSS" and absf(lane-float(p.goal))<0.08: p.phase="READY"
	return p
