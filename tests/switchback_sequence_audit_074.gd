extends RefCounted
## Test-only sequence audit. Each event tracks one actual rival.
## A completed sequence is observational, not an ablation/causal proof.
const S=preload("res://scripts/core/race_switchback_074.gd")
const WINDOW_TICKS:=75 # 15 seconds at fixed 0.2s sporting ticks

static func observe(pending: Dictionary, c: Dictionary, old: Dictionary, current: Dictionary, before: Dictionary, length: float, tick: int) -> Dictionary:
	var id: int=int(c.id)
	var cut: Dictionary=c.get(S.KEY,{})
	var effective: bool=bool(cut.get("effective_cross",false))
	if not pending.has(id) and effective:
		var rival_id: int=int(cut.get("rival",-1))
		var direction: float=float(cut.get("direction",0.0))
		if current.has(rival_id) and before.has(rival_id) and direction*float(cut.get("entry_lane",0.0))< -0.35:
			var gap_before: float=(float(old.progress)-float(before[rival_id].progress))*length
			if gap_before<=-S.BODY and gap_before>=-30.0 and absf(direction)==1.0:
				pending[id]={"rival":rival_id,"direction":direction,"start":tick,"apex":float(cut.apex),"center":false,"crossed":false,"steps":0,"entry_lane":float(cut.entry_lane),"start_gap_units":gap_before}
	if not pending.has(id): return {}
	var p: Dictionary=pending[id]
	var rival_id: int=int(p.rival)
	if not current.has(rival_id) or not before.has(rival_id) or tick-int(p.start)>WINDOW_TICKS:
		pending.erase(id)
		return {"event":"expired","center":bool(p.center),"attack_seen":bool(p.get("attack_seen",false)),"closest_gap_units":float(p.get("closest_gap_units",p.start_gap_units))}
	var rival: Dictionary=current[rival_id]
	var rival_old: Dictionary=before[rival_id]
	for actor in [c,old,rival,rival_old]:
		if bool(actor.get("finished",false)) or float(actor.get("pit_left",0.0))>0.0 or bool(actor.get("in_pit",false)):
			pending.erase(id)
			return {"event":"interrupted"}
	var gap: float=(float(c.progress)-float(rival.progress))*length
	var prior_gap: float=(float(old.progress)-float(rival_old.progress))*length
	if absf(gap)>38.0 or (not cut.is_empty() and int(cut.get("rival",-1))!=rival_id):
		pending.erase(id)
		return {"event":"interrupted"}
	var direction: float=float(p.direction)
	if effective and int(cut.rival)==rival_id and is_equal_approx(float(cut.apex),float(p.apex)) and direction*float(cut.actual_step)>0.0:
		p.steps=int(p.steps)+1
		if not bool(p.center) and direction*float(old.race_lane)<=0.0 and direction*float(c.race_lane)>0.0 and prior_gap<=-S.BODY and gap<=-S.BODY:
			p.center=true
			p.center_tick=tick
			return {"event":"center_cross"}
	p["closest_gap_units"]=maxf(float(p.get("closest_gap_units",p.start_gap_units)),gap)
	if bool(p.center) and int(c.get("combat_target_id",-1))==rival_id and str(c.get("combat_state","")) in S.ATTACK:
		p["attack_seen"]=true
	if not bool(p.center):
		if gap>0.0:
			pending.erase(id)
			return {"event":"interrupted"}
		return {}
	# After the actual cutback, the same driver must take the lead in a
	# separate occupied corridor and subsequently clear one full body.
	if not bool(p.crossed) and prior_gap<=0.0 and gap>0.0:
		if absf(float(c.race_lane)-float(rival.race_lane))<S.WIDTH-0.000001:
			pending.erase(id)
			return {"event":"interrupted"}
		p.crossed=true
		p.pass_tick=tick
		return {"event":"order_cross"}
	if bool(p.crossed):
		if gap<=0.0:
			pending.erase(id)
			return {"event":"interrupted"}
		if gap>=S.BODY:
			var report: Dictionary=p.duplicate()
			report.event="completed"
			report.driver=id
			report.finish_tick=tick
			report.final_gap_units=gap
			pending.erase(id)
			return report
	return {}
