extends RefCounted
## Stage 30. Passive observer of consecutive frozen RaceEngine snapshots.
## Physical centre-to-centre distance is inferred from declared lap length.
## Runtime lane coordinates remain schematic: no side/width authorization,
## no motion, pace, steering, events, RNG, or sporting-state mutation.

const MIN_GAP_M: float=8.0
const MAX_GAP_M: float=60.0
const MIN_CLOSING_MPS: float=0.5
const HORIZON_S: float=8.0

static func _active(c: Dictionary) -> bool:
	return not bool(c.get("finished",false)) and not bool(c.get("disqualified",false)) and not bool(c.get("pit_request",false)) and float(c.get("pit_left",0.0))<=0.0 and float(c.progress)>=0.0

static func _index(frame: Dictionary) -> Dictionary:
	var out: Dictionary={}
	if not frame.get("cars",null) is Array: return {}
	for c in frame.cars:
		if not c is Dictionary or not c.has("id") or not c.has("progress"): return {}
		var id: int=int(c.id)
		if id<0 or out.has(id) or not is_finite(float(c.progress)) or not is_finite(float(c.get("pit_left",0.0))): return {}
		out[id]=c
	return out

static func _nearest(c: Dictionary,all: Dictionary,lap_m: float) -> Dictionary:
	var best: float=INF
	var rival: int=-1
	for other_id in all:
		if int(other_id)==int(c.id): continue
		var other: Dictionary=all[other_id]
		if not _active(other): continue
		var gap: float=fposmod(float(other.progress)-float(c.progress),1.0)*lap_m
		if gap<best or (gap==best and int(other_id)<rival):
			best=gap
			rival=int(other_id)
	return {"rival_id":rival,"gap_m":best}

# Caller owns session identity and previous snapshot storage. Reject
# mismatched track, roster, time, profile, or non-running frames.
static func observe(previous: Dictionary,current: Dictionary) -> Dictionary:
	var invalid: Dictionary={"valid":false,"reason":"invalid_frames","observations":[],"sporting_ready":false}
	if not previous.get("track",null) is Dictionary or not current.get("track",null) is Dictionary: return invalid
	var p_track: Dictionary=previous.track
	var c_track: Dictionary=current.track
	var lap_m: float=float(c_track.get("lap_km",0.0))*1000.0
	var dt: float=float(current.get("time",-INF))-float(previous.get("time",-INF))
	if not is_finite(lap_m) or lap_m<=2.0*MAX_GAP_M or not is_finite(dt) or dt<0.05 or dt>1.000001: return invalid
	if str(c_track.get("code","")).is_empty() or str(p_track.get("code",""))!=str(c_track.code) or float(p_track.get("lap_km",-1.0))!=float(c_track.lap_km): return invalid
	if str(previous.get("profile",""))!=str(current.get("profile","")) or not bool(previous.get("running",false)) or not bool(current.get("running",false)) or bool(previous.get("finished",false)) or bool(current.get("finished",false)): return invalid
	var before: Dictionary=_index(previous)
	var after: Dictionary=_index(current)
	if before.is_empty() or after.is_empty() or before.size()!=after.size(): return invalid
	var ids: Array=after.keys()
	ids.sort()
	for id in ids:
		if not before.has(id): return invalid
	var rows: Array=[]
	for id in ids:
		var c: Dictionary=after[id]
		var old: Dictionary=before[id]
		if not _active(c) or not _active(old): continue
		var nearest: Dictionary=_nearest(c,after,lap_m)
		var rival_id: int=nearest.rival_id
		var row: Dictionary={"car_id":id,"rival_id":rival_id,"opportunity":false,"reason":"no_nearby_rival","sporting_ready":false}
		if rival_id<0 or float(nearest.gap_m)>MAX_GAP_M:
			rows.append(row)
			continue
		var gap: float=nearest.gap_m
		row["center_gap_m"]=gap
		var rival: Dictionary=after[rival_id]
		var old_rival: Dictionary=before[rival_id]
		var old_nearest: Dictionary=_nearest(old,before,lap_m)
		if not _active(old_rival) or int(old_nearest.rival_id)!=rival_id:
			row["reason"]="rival_changed_or_inactive"
		elif gap<MIN_GAP_M:
			row["reason"]="too_close_or_overlap"
		elif float(rival.progress)<=float(c.progress) or float(rival.progress)-float(c.progress)>=0.5 or float(old_rival.progress)<=float(old.progress) or float(old_rival.progress)-float(old.progress)>=0.5:
			row["reason"]="physical_rival_not_position_target"
		else:
			var speed: float=(float(c.progress)-float(old.progress))*lap_m/dt
			var rival_speed: float=(float(rival.progress)-float(old_rival.progress))*lap_m/dt
			if not is_finite(speed) or not is_finite(rival_speed) or speed<0.0 or rival_speed<0.0 or speed>120.0 or rival_speed>120.0:
				row["reason"]="invalid_observed_motion"
			else:
				var closing: float=speed-rival_speed
				row["observed_speed_mps"]=speed
				row["rival_speed_mps"]=rival_speed
				row["closing_mps"]=closing
				row["reason"]="not_closing"
				if closing>=MIN_CLOSING_MPS:
					var eta: float=(gap-MIN_GAP_M)/closing
					row["linear_eta_to_min_gap_s"]=eta
					row["reason"]="outside_horizon"
					if eta<=HORIZON_S:
						row["opportunity"]=true
						row["reason"]="closing_opportunity_only"
		rows.append(row)
	return {"valid":true,"dt_s":dt,"observations":rows,"sporting_ready":false,"motion_authorized":false}
