extends RefCounted
## Stage 31: isolated force-coupled A/B proposal, not a sporting revision.
## Use one selected existing wake, same clean target pace and existing
## 045 vehicle envelope. No duplicate legacy lap-time adjustment or KERS
## debit. Neither proposal is settled into the actual race.

const P = preload("res://scripts/core/race_powertrain_070.gd")
const T = preload("res://scripts/core/race_tyre_grip_071.gd")
const V = preload("res://scripts/core/race_vehicle_dynamics_072.gd")
const L = preload("res://scripts/core/race_longitudinal_069.gd")
const A = preload("res://scripts/core/race_aero_wake_091711.gd")

static func compare(car: Dictionary,curve: Dictionary,clean_pace_s: float,lap_m: float,dt: float,weather: Dictionary,effect: Dictionary) -> Dictionary:
	if car.is_empty() or curve.is_empty() or not car.has(L.KEY): return {}
	for value in [clean_pace_s,lap_m,dt,float(car[L.KEY])]:
		if not is_finite(float(value)): return {}
	if clean_pace_s<=0.0 or lap_m<=300.0 or dt<=0.0 or dt>0.2 or float(car[L.KEY])<0.0 or float(car[L.KEY])>L.MAX_MPS: return {}
	for key in ["legacy_factor","load","mean","ahead_load","progress"]:
		if not curve.has(key) or not is_finite(float(curve[key])): return {}
	if float(curve.legacy_factor)<=0.0: return {}
	var tow: float=float(effect.get("tow_fraction",0.0))
	var dirty: float=float(effect.get("dirty_fraction",0.0))
	if not is_finite(tow) or not is_finite(dirty) or tow<0.0 or tow>A.TOW_FRACTION or dirty<0.0 or dirty>A.DIRTY_FRACTION: return {}
	if (tow>0.0 or dirty>0.0) and (int(effect.get("source_id",-1))<0 or int(effect.get("source_id",-1))==int(car.get("id",-1))): return {}
	var base: Dictionary=curve.duplicate(true)
	base[T.KEY]=true
	base[P.KEY]=true
	base[V.KEY]=true
	# Caller passes a clean pace; never use AeroWake.apply. Same DRS
	# state and zero KERS offer in both arms, no second reservoir owner.
	var delivery: Dictionary={"drs_active":bool(curve.get("power_delivery_070",{}).get("drs_active",false)),"kers_power_kw":0.0,"tow_fraction":0.0,"dirty_fraction":0.0}
	base["power_delivery_070"]=delivery
	var with_wake: Dictionary=base.duplicate(true)
	with_wake["power_delivery_070"]["tow_fraction"]=tow
	with_wake["power_delivery_070"]["dirty_fraction"]=dirty
	var clean: Dictionary=V.propose(car,base,clean_pace_s,lap_m,dt,weather)
	var wake: Dictionary=V.propose(car,with_wake,clean_pace_s,lap_m,dt,weather)
	if not clean.has(P.KEY) or not wake.has(P.KEY) or not clean.has(T.KEY) or not wake.has(T.KEY) or not clean.has(V.KEY) or not wake.has(V.KEY): return {}
	for arm in [clean,wake]:
		for value in [arm.speed_mps,arm.distance_m,arm[P.KEY].aero_drag_n,arm[T.KEY].downforce_n,arm[T.KEY].lateral_capacity_mps2,arm[V.KEY].net_force_n]:
			if not is_finite(float(value)): return {}
		if float(arm.speed_mps)<0.0 or float(arm.speed_mps)>L.MAX_MPS or float(arm.distance_m)<0.0 or float(arm[P.KEY].aero_drag_n)<0.0 or float(arm[T.KEY].downforce_n)<0.0: return {}
	var drag_saved: float=float(clean[P.KEY].aero_drag_n)-float(wake[P.KEY].aero_drag_n)
	var downforce_lost: float=float(clean[T.KEY].downforce_n)-float(wake[T.KEY].downforce_n)
	if drag_saved< -0.000001 or downforce_lost< -0.000001: return {}
	return {"valid":true,"physics_coupled_in_proposal":true,"motion_authorized":false,"sporting_ready":false,"legacy_pace_adjustment_applied":false,"source_id":int(effect.get("source_id",-1)),"clean_pace_s":clean_pace_s,"dt_s":dt,"clean":clean,"wake":wake,"drag_saved_n":drag_saved,"downforce_lost_n":downforce_lost,"delta_speed_mps":float(wake.speed_mps)-float(clean.speed_mps),"delta_distance_m":float(wake.distance_m)-float(clean.distance_m)}
