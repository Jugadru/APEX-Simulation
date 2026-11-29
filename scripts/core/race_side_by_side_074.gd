extends RefCounted
## 048 bilateral occupancy memory. Only legal occupied lanes can be held.
## Schematic corridor units, not SI; longitudinal physics stays unchanged.
const KEY := "side_by_side_074"
const WIDTH := 2.95
const ENTER_GAP := 7.4
const RELEASE_GAP := 11.4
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
			if not retained and gap>ENTER_GAP: continue
			# Refuse ambiguous three-wide pairs; ordinary swept solver handles them.
			var blocked: bool=false
			for third in order:
				if int(third.id) in [id,other]: continue
				if absf(float(third.progress)-float(c.progress))*length<=ENTER_GAP and absf(float(third.race_lane)-float(c.race_lane))<WIDTH-0.000001:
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
		pairs[id]={"rival":other,"side":signf(lane-float(d.race_lane)),"lane":lane,"duration_s":age+dt,"gap_units":gap,"hold_changed":false}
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

static func settle(id: int, pairs: Dictionary, result: Dictionary, length: float) -> Dictionary:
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
	return settled
