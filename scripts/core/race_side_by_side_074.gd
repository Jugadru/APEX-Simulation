extends RefCounted
## 048 bilateral occupancy memory. Only legal occupied lanes can be held.
## Schematic corridor units, not SI; longitudinal physics stays unchanged.
const KEY := "side_by_side_074"
const WIDTH := 2.95
const BODY := 6.4
const ENTER_GAP := BODY
const RELEASE_GAP := 11.4
const CLEAR_GRACE_S := 1.2
const MAX_PATH_OFFSET := 0.025
const L = preload("res://scripts/core/race_longitudinal_069.gd")
const B = preload("res://scripts/core/race_braking_intelligence_0731.gd")
const ATTACK := ["preparing","attacking","duel"]

static func eligible(car: Dictionary, intent: Dictionary, limit: float, narrow: bool) -> bool:
	return not narrow and absf(float(car.get("race_lane",0.0)))<=limit+0.000001 and not intent.has("traffic_yield_to") and str(intent.get("defense_origin",""))!="blue_flag"

static func pair_frame(order: Array, intents: Dictionary, here: Dictionary, ahead: Dictionary, narrowing: Dictionary, length: float, dt: float) -> Dictionary:
	var choices: Dictionary={}
	var scores: Dictionary={}
	var by_id: Dictionary={}
	for c in order: by_id[int(c.id)]=c
	for c in order:
		var id: int=int(c.id)
		var a: Dictionary=intents[id]
		if not eligible(c,a,minf(float(here[id]),float(ahead[id])),bool(narrowing.get(id,false))): continue
		var old: Dictionary=c.get(KEY,{})
		for d in order:
			var other: int=int(d.id)
			if other==id: continue
			var gap: float=absf(float(c.progress)-float(d.progress))*length
			if gap>RELEASE_GAP: continue
			var separation: float=float(c.race_lane)-float(d.race_lane)
			if absf(separation)<WIDTH-0.000001: continue
			var b: Dictionary=intents[other]
			if not eligible(d,b,minf(float(here[other]),float(ahead[other])),bool(narrowing.get(other,false))): continue
			# Do not supersede a commitment to a third car.
			if (str(a.state) in ATTACK and int(a.target)!=other) or (str(b.state) in ATTACK and int(b.target)!=id): continue
			if (int(a.defending)>=0 and int(a.defending)!=other) or (int(b.defending)>=0 and int(b.defending)!=id): continue
			var prior: Dictionary=d.get(KEY,{})
			var retained: bool=int(old.get("rival",-1))==other and int(prior.get("rival",-1))==id and float(old.get("side",0.0))*separation>0.0
			if not retained and gap>=ENTER_GAP: continue
			if retained and gap>=BODY and maxf(float(old.get("clear_s",0.0)),float(prior.get("clear_s",0.0)))>=CLEAR_GRACE_S-0.000001: continue
			# Refuse ambiguous three-wide pairs; ordinary swept solver handles them.
			var blocked: bool=false
			for third in order:
				if int(third.id) in [id,other]: continue
				if absf(float(third.progress)-float(c.progress))*length<=BODY and absf(float(third.progress)-float(d.progress))*length<=BODY:
					blocked=true;break
			if blocked: continue
			var score: float=gap-(100.0 if retained else 0.0)
			if not scores.has(id) or score<float(scores[id]) or (score==float(scores[id]) and other<int(choices[id])):
				scores[id]=score;choices[id]=other
	var pairs: Dictionary={}
	for id in choices:
		var other: int=int(choices[id])
		if int(choices.get(other,-1))!=int(id): continue
		var c: Dictionary=by_id[id]
		var d: Dictionary=by_id[other]
		var old: Dictionary=c.get(KEY,{})
		var lane: float=float(c.race_lane)
		var gap: float=absf(float(c.progress)-float(d.progress))*length
		var age: float=float(old.get("duration_s",0.0)) if int(old.get("rival",-1))==other else 0.0
		var same: bool=int(old.get("rival",-1))==other
		pairs[id]={"rival":other,"side":signf(lane-float(d.race_lane)),"lane":lane,"duration_s":age+dt,"gap_units":gap,"hold_changed":false,"clear_s":float(old.get("clear_s",0.0)) if same else 0.0,"overlap_s":float(old.get("overlap_s",0.0)) if same else 0.0,"path_factor":1.0,"line":"neutral","path_distance_delta_m":0.0}
	return pairs

static func hold(pairs: Dictionary, intents: Dictionary) -> void:
	for id in pairs:
		var a: Dictionary=intents[id]
		var p: Dictionary=pairs[id]
		var lane: float=float(p.lane)
		var memory: Dictionary=a.get("independent_memory",{})
		p.hold_changed=absf(float(a.goal)-lane)>0.000001 or absf(float(memory.get("wanted",lane))-lane)>0.000001
		a.goal=lane
		if not memory.is_empty():
			memory.mode="SIDE_BY_SIDE"
			memory.aim=lane
			memory.wanted=lane
			memory.velocity=0.0
		# No changes to combat events, targets, charge, pace or progress.

# Schematic offset geometry, not a measured SI radius or extra grip.
static func path_geometry(curve: Dictionary, lane: float) -> Dictionary:
	var local_load: float=clampf(float(curve.get("load",0.0)),0.0,1.0)
	var direction: float=0.0
	var best: float=0.0
	for corner in curve.get("corners",[]):
		var delta: float=fposmod(float(curve.progress)-float(corner.apex)+0.5,1.0)-0.5
		var bins: float=float(corner.get("brake_bins",6.0)) if delta<0.0 else float(corner.get("exit_bins",6.0))
		var weight: float=float(corner.severity)*maxf(0.0,1.0-absf(delta)*256.0/maxf(1.0,bins))
		if weight>best:
			best=weight
			direction=signf(float(corner.get("direction",0.0)))
	var offset: float=MAX_PATH_OFFSET*clampf(lane/2.95,-1.0,1.0)*direction*minf(local_load,best)
	return {"factor":1.0-offset,"line":"inside" if offset>0.000001 else ("outside" if offset < -0.000001 else "neutral")}

static func apply_path(car: Dictionary, curve: Dictionary, physical: Dictionary, pair: Dictionary, dt: float, weather: Dictionary) -> Dictionary:
	var g: Dictionary=path_geometry(curve,float(pair.lane))
	var factor: float=float(g.factor)
	pair.path_factor=factor
	pair.line=g.line
	var original_distance: float=float(physical.distance_m)
	if factor<1.0 and physical.has(B.KEY):
		var target: float=float(physical[B.KEY].target_mps)*sqrt(factor)
		var previous: float=clampf(float(car.get(L.KEY,target)),0.0,L.MAX_MPS)
		var limits: Dictionary=L.rates(previous,L.grip(car,weather))
		var adjusted: Dictionary=L.integrate(previous,target,float(limits.accel),float(limits.brake),dt)
		physical.speed_mps=adjusted.speed_mps
		physical.distance_m=adjusted.distance_m
	pair.path_distance_delta_m=float(physical.distance_m)/factor-original_distance
	return physical

static func settle(id: int, pairs: Dictionary, result: Dictionary, length: float, dt: float) -> Dictionary:
	if not pairs.has(id): return {}
	var p: Dictionary=pairs[id]
	var other: int=int(p.rival)
	if not result.has(other): return {}
	var a: Dictionary=result[id]
	var b: Dictionary=result[other]
	var gap: float=absf(float(a.progress)-float(b.progress))*length
	var separation: float=float(a.states.race_lane)-float(b.states.race_lane)
	if gap>RELEASE_GAP or absf(separation)<WIDTH-0.000001 or separation*float(p.side)<=0.0: return {}
	var settled: Dictionary=p.duplicate()
	settled.gap_units=gap
	if gap<BODY:
		settled.overlap_s=float(p.overlap_s)+dt
		settled.clear_s=0.0
	else:
		settled.overlap_s=0.0
		settled.clear_s=float(p.clear_s)+dt
		if float(settled.clear_s)>=CLEAR_GRACE_S-0.000001: return {}
	return settled
