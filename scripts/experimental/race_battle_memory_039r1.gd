extends RefCounted
## 39R.1: opt-in observation memory, never a sporting command.
## The owner provides a unique session epoch; bind a fresh instance after
## reset/seek/restore. Object identity is checked but never serialized.
const Judgement = preload("res://scripts/experimental/race_driver_judgement_033.gd")
const Observer = preload("res://scripts/experimental/race_opportunity_observer.gd")
const MAX_CARS: int = 40
var _session: Object
var _race: Object
var _key: String = ""
var _revision: String = ""
var _stride: int = 0
var _tick: int = -1
var _history: Array = []
var _drivers: Dictionary = {}

static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

# Keep only inputs used by stages 30/33; no events, RNG, or mutable references.
static func _project(frame: Dictionary) -> Dictionary:
	if not frame.get("track") is Dictionary or not frame.get("weather") is Dictionary or not frame.get("cars") is Array: return {}
	if not _number(frame.get("time")) or not _number(frame.track.get("lap_km")): return {}
	if float(frame.track.lap_km)<=120.0/1000.0 or str(frame.track.get("code","")).is_empty(): return {}
	if not bool(frame.get("running",false)) or bool(frame.get("finished",false)): return {}
	if frame.cars.size()<2 or frame.cars.size()>MAX_CARS: return {}
	var indexed: Dictionary = {}
	for car in frame.cars:
		if not car is Dictionary or not car.get("id") is int or not _number(car.get("progress")) or not _number(car.get("pit_left",0.0)): return {}
		var id: int = car.id
		if id<0 or indexed.has(id): return {}
		var row: Dictionary = {"id":id,"progress":float(car.progress),"pit_left":float(car.get("pit_left",0.0))}
		for flag in ["finished","disqualified","pit_request"]:
			row[flag]=bool(car.get(flag,false))
		for field in ["risk_tolerance","skill","spatial_awareness","wear"]:
			row[field]=car.get(field) if _number(car.get(field)) else null
		var soul: Dictionary = {}
		if car.get("driver_soul") is Dictionary:
			soul["version"]=str(car.driver_soul.get("version",""))
			for field in ["initiative","confidence","pressure","focus"]:
				soul[field]=car.driver_soul.get(field) if _number(car.driver_soul.get(field)) else null
		row["driver_soul"]=soul
		indexed[id]=row
	var ids: Array = indexed.keys()
	ids.sort()
	var cars: Array = []
	for id in ids: cars.append(indexed[id])
	var wet: Variant = frame.weather.get("wetness_factor")
	return {"time":float(frame.time),"track":{"code":str(frame.track.code),"lap_km":float(frame.track.lap_km)},"profile":str(frame.get("profile","")),"running":true,"finished":false,"cars":cars,"weather":{"wetness_factor":wet if _number(wet) else null}}

func _result(ok: bool, reason: String) -> Dictionary:
	return {"ok":ok,"reason":reason,"last_tick":_tick,"motion_authorized":false,"sporting_ready":false}

func begin(session: Object, epoch: String, stride: int = 5) -> Dictionary:
	if not _key.is_empty(): return _result(false,"already_bound")
	if not is_instance_valid(session) or epoch.strip_edges().is_empty() or epoch.length()>128 or not stride in [1,2,5]: return _result(false,"invalid_binding")
	if not is_instance_valid(session.race) or not session.tick is int or int(session.tick)<0: return _result(false,"invalid_session")
	var frame: Dictionary = _project(session.race.get_state_snapshot())
	if frame.is_empty(): return _result(false,"invalid_frame")
	_session=session
	_race=session.race
	_revision=str(session.recorded_simulation_revision)
	_key=epoch
	_stride=stride
	_tick=int(session.tick)
	_history=[frame]
	for car in frame.cars:
		_drivers[int(car.id)]={"active":{},"started":0,"closed":0,"rivals":{},"last_closed":{}}
	return _result(true,"bound")

func sample(session: Object, epoch: String) -> Dictionary:
	if _key.is_empty() or not is_instance_valid(session) or session!=_session or epoch!=_key: return _result(false,"session_mismatch")
	if session.race!=_race or str(session.recorded_simulation_revision)!=_revision: return _result(false,"session_changed")
	if not session.tick is int or int(session.tick)!=_tick+_stride: return _result(false,"nonconsecutive_tick")
	var now: int = int(session.tick)
	var frame: Dictionary = _project(_race.get_state_snapshot())
	if frame.is_empty(): return _result(false,"invalid_frame")
	if absf(float(frame.time)-float(_history[-1].time)-0.2*float(_stride))>0.000001: return _result(false,"clock_mismatch")
	var next: Array = _history.duplicate()
	next.append(frame)
	# Retain at most two seconds of contiguous evidence (11 frames at 5 Hz).
	while next.size()>int(10.0/float(_stride))+1: next.pop_front()
	var assessed: Dictionary = Judgement.assess(next)
	if not bool(assessed.get("valid",false)): return _result(false,"invalid_history")
	var rows: Dictionary = {}
	for row in assessed.judgements: rows[int(row.car_id)]=row
	for id in _drivers:
		var state: Dictionary = _drivers[id]
		var row: Dictionary = rows.get(id,{})
		var ready: bool = bool(row.get("planning_ready",false))
		var rival: int = int(row.get("rival_id",-1))
		var active: Dictionary = state.active
		if not active.is_empty():
			if ready and rival==int(active.rival):
				active.last_tick=now
				continue
			var record: Dictionary = state.rivals[int(active.rival)]
			record.closed=int(record.closed)+1
			state.closed=int(state.closed)+1
			state.last_closed={"rival":active.rival,"serial":active.serial,"start_tick":active.start_tick,"last_tick":active.last_tick,"end_tick":now,"reason":"rival_changed" if rival>=0 and rival!=int(active.rival) else str(row.get("reason","ineligible"))}
			state.active={}
			# Never open another episode in the same sample as a close.
			continue
		if ready and rival!=id and _drivers.has(rival):
			var record: Dictionary = state.rivals.get(rival,{"started":0,"closed":0})
			record.started=int(record.started)+1
			state.rivals[rival]=record
			state.started=int(state.started)+1
			state.active={"rival":rival,"serial":state.started,"start_tick":now,"last_tick":now}
	_history=next
	_tick=now
	return _result(true,"observed")

func view() -> Dictionary:
	var drivers: Array = []
	for id in _drivers:
		var state: Dictionary = _drivers[id].duplicate(true)
		state["car_id"]=id
		drivers.append(state)
	return {"schema":1,"epoch":_key,"revision":_revision,"last_tick":_tick,"history_size":_history.size(),"drivers":drivers,"motion_authorized":false,"sporting_ready":false}
