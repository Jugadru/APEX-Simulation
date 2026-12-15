extends RefCounted
## Accepted-sample diagnostic intention lifecycle. Never a maneuver.
const RECOVERY_TICKS: int=5
const BUILD_TICKS: int=5

static func initial(tick: int) -> Dictionary:
	return {"phase":"idle","kind":"","rival_id":-1,"since_tick":-1,"last_tick":tick,"blocked_until":tick,"opened":0,"cancelled":0,"resets":0,"last_cancel":"","reason":"bound","motion_authorized":false,"sporting_ready":false}

static func _clear(s: Dictionary) -> void:
	s.kind=""
	s.rival_id=-1
	s.since_tick=-1

static func _cool(s: Dictionary,tick: int,reason: String) -> void:
	if s.phase=="active":
		s.cancelled+=1
		s.last_cancel=reason
	else:
		s.resets+=1
	s.phase="cooldown"
	s.blocked_until=tick+RECOVERY_TICKS
	s.reason=reason
	_clear(s)

# Trusted adapter supplies current upstream diagnostic intent and fresh gate.
# Integer ticks at 5Hz; no credit for time before the first qualifying sample.
static func advance(previous: Dictionary,tick: int,stride: int,input_row: Dictionary) -> Dictionary:
	if not stride in [1,2,5] or tick!=int(previous.last_tick)+stride: return {"ok":false,"state":previous.duplicate(true)}
	var s: Dictionary=previous.duplicate(true)
	s.last_tick=tick
	var kind: String=str(input_row.get("kind",""))
	var rival: Variant=input_row.get("rival_id",-1)
	var ready: bool=input_row.get("ready")==true and kind in ["attack","defense"] and rival is int and int(rival)>=0
	var reason: String=str(input_row.get("reason","invalid_context"))
	var same: bool=ready and kind==s.kind and rival==s.rival_id
	if s.phase=="active":
		if not ready: _cool(s,tick,reason)
		elif not same: _cool(s,tick,"rival_or_intent_changed")
		elif input_row.get("continuation_compatible")!=true: _cool(s,tick,"incompatible_continuation")
		else: s.reason="retain_diagnostic"
	elif s.phase=="building":
		if not ready: _cool(s,tick,reason)
		elif not same: _cool(s,tick,"rival_or_intent_changed")
		elif tick-int(s.since_tick)>=BUILD_TICKS:
			s.phase="active"
			s.opened+=1
			s.reason="new_diagnostic_intent"
		else: s.reason="building_fresh_evidence"
	else:
		if tick<int(s.blocked_until):
			s.phase="cooldown"
			s.reason="recovery_wait"
		elif ready:
			s.phase="building"
			s.kind=kind
			s.rival_id=rival
			s.since_tick=tick
			s.reason="building_fresh_evidence"
		else:
			s.phase="idle"
			s.reason=reason
	return {"ok":true,"state":s}
