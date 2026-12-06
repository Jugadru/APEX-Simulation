extends RefCounted
## APEX v0.6.2.5 - dry-race whole-distance stint planner, no RNG.
## Uses game balance tyre curves (NOT official lap-time telemetry).
## Decision is advisory; manual schedules are never overwritten.
const Strategy = preload("res://scripts/core/race_strategy.gd")
const Rules = preload("res://scripts/core/race_rules.gd")
const Perf = preload("res://scripts/debug/apex_perf_trace_0657.gd")
const MAX_STOPS: int = 5
const MAX_USABLE_WEAR: float = 96.0
const BIG_COST: float = 1.0e12
# 066723: dry-strategy suffix tables depend only on the *zero-wear* tyre
# prefixes and race horizon, not on the driver's current tyre wear. Keep
# a bounded exact-input cache outside RaceEngine and its replay/sporting state.
const MAX_SHARED_CONTEXTS: int = 28
static var _shared_tail_memos: Dictionary = {}
static var _shared_tail_order: Array[String] = []

# Experimental, process-local, disabled by default. At most 64 curves of
# 129 numeric entries. Never caches current tyre wear or sporting state.
const MAX_PREFIX_CONTEXTS_047: int = 64
const MAX_PREFIX_LAPS_047: int = 128
static var experimental_exact_prefix_cache_047: bool = false
static var _prefix_cache_047: Dictionary = {}
static var _prefix_order_047: Array[String] = []

static func clear_prefix_cache_047() -> void:
	_prefix_cache_047.clear()
	_prefix_order_047.clear()

# Separate bounded experimental tables. Absolute position is safe only
# with the same finish lap, ordered compounds, exact fresh-tyre parameters,
# required mask and effective pit loss. First-stint wear remains uncached.
const MAX_CROSS_CONTEXTS_047: int = 8
const MAX_CROSS_LAPS_047: int = 128
static var experimental_cross_lap_047: bool = false
static var _cross_memos_047: Dictionary = {}
static var _cross_order_047: Array[String] = []

static func clear_cross_cache_047() -> void:
	_cross_memos_047.clear()
	_cross_order_047.clear()

static func _cross_memo_047(key: String) -> Dictionary:
	if _cross_memos_047.has(key):
		_cross_order_047.erase(key)
		_cross_order_047.append(key)
		if Perf.enabled:
			Perf.count(&"strategy.memo_hit")
			Perf.count(&"strategy.cross_hit")
		return _cross_memos_047[key]
	if Perf.enabled:
		Perf.count(&"strategy.memo_miss")
		Perf.count(&"strategy.cross_miss")
	var table: Dictionary = {}
	_cross_memos_047[key] = table
	_cross_order_047.append(key)
	while _cross_order_047.size() > MAX_CROSS_CONTEXTS_047:
		_cross_memos_047.erase(_cross_order_047.pop_front())
		if Perf.enabled:
			Perf.count(&"strategy.memo_eviction")
			Perf.count(&"strategy.cross_eviction")
	return table

# Independent opt-in representation of the cross-lap recurrence. Every
# dense slot contains exactly one binary64 cost and one signed successor.
# -2 = uncomputed; -1 = terminal/no stop; >=0 = next state.
class CompactMemo047:
	var costs := PackedFloat64Array()
	var links := PackedInt32Array()
	var computed: int = 0

	func _init(slots: int) -> void:
		costs.resize(slots)
		links.resize(slots)
		links.fill(-2)

static var experimental_compact_state_047: bool = false
static var _compact_memos_047: Dictionary = {}
static var _compact_order_047: Array[String] = []

# Experimental segmented LRU. A second access promotes a context, while
# the least recently reused protected context returns to probation when
# protection is full. Never expands the existing eight-table budget.
const MAX_PROTECTED_CONTEXTS_047: int = 4
static var experimental_adaptive_retention_047: bool = false
static var _compact_protected_047: Array[String] = []

static func clear_compact_cache_047() -> void:
	_compact_memos_047.clear()
	_compact_order_047.clear()
	_compact_protected_047.clear()

static func _compact_promote_047(key: String) -> void:
	var already_protected: bool = _compact_protected_047.has(key)
	_compact_protected_047.erase(key)
	_compact_protected_047.append(key)
	if not already_protected and Perf.enabled:
		Perf.count(&"strategy.retention_promotion")
	while _compact_protected_047.size() > MAX_PROTECTED_CONTEXTS_047:
		_compact_protected_047.pop_front()
		if Perf.enabled: Perf.count(&"strategy.retention_demotion")

static func _compact_victim_047() -> String:
	var victim: String = _compact_order_047[0]
	if experimental_adaptive_retention_047:
		for key in _compact_order_047:
			if not _compact_protected_047.has(key):
				victim = key
				break
		if victim != _compact_order_047[0] and Perf.enabled:
			Perf.count(&"strategy.retention_protected_skip")
	_compact_protected_047.erase(victim)
	_compact_order_047.erase(victim)
	return victim

static func _compact_memo_047(key: String, laps: int) -> CompactMemo047:
	if not experimental_adaptive_retention_047 and not _compact_protected_047.is_empty():
		_compact_protected_047.clear()
	if _compact_memos_047.has(key):
		_compact_order_047.erase(key)
		_compact_order_047.append(key)
		if experimental_adaptive_retention_047:
			_compact_promote_047(key)
		if Perf.enabled:
			Perf.count(&"strategy.memo_hit")
			Perf.count(&"strategy.cross_hit")
		return _compact_memos_047[key]
	if Perf.enabled:
		Perf.count(&"strategy.memo_miss")
		Perf.count(&"strategy.cross_miss")
	# Evict before allocating the ninth table; no temporary extra table.
	while _compact_order_047.size() >= MAX_CROSS_CONTEXTS_047:
		_compact_memos_047.erase(_compact_victim_047())
		if Perf.enabled:
			Perf.count(&"strategy.memo_eviction")
			Perf.count(&"strategy.cross_eviction")
	var table := CompactMemo047.new((laps+1)*2*4*(MAX_STOPS+1))
	_compact_memos_047[key] = table
	_compact_order_047.append(key)
	return table

static func _compact_key_047(position: int, tyre_idx: int, mask: int, stops_done: int) -> int:
	return (((position * 2 + tyre_idx) * 4 + mask) * (MAX_STOPS + 1) + stops_done)

static func _compact_tail_047(position: int, tyre_idx: int, mask: int, stops_done: int,
		ctx: Dictionary, memo: CompactMemo047) -> float:
	var key: int = _compact_key_047(position,tyre_idx,mask,stops_done)
	if memo.links[key] != -2:
		return memo.costs[key]
	var remaining: int = int(ctx["remaining"]) - position
	var names: Array = ctx["names"]
	var prefixes: Dictionary = ctx["prefixes"]
	var prefix: Array = prefixes[str(names[tyre_idx])]
	var total_mask: int = int(ctx["required_mask"])
	var best_cost: float = BIG_COST
	var best_link: int = -1
	if remaining >= 0 and (mask & total_mask) == total_mask and float(prefix[remaining]) < BIG_COST:
		best_cost = float(prefix[remaining])
	if stops_done < MAX_STOPS:
		# Same iteration order, arithmetic and strict epsilon as _tail().
		for duration in range(1,remaining):
			var segment_cost: float = float(prefix[duration])
			if segment_cost >= BIG_COST:
				break
			for next_idx in range(names.size()):
				var next_mask: int = mask | (1 << next_idx)
				var next_cost: float = _compact_tail_047(position+duration,next_idx,next_mask,stops_done+1,ctx,memo)
				var candidate: float = segment_cost + float(ctx["pit_loss"]) + next_cost
				if candidate < best_cost - 0.00001:
					best_cost = candidate
					best_link = _compact_key_047(position+duration,next_idx,next_mask,stops_done+1)
	memo.costs[key] = best_cost
	memo.links[key] = best_link
	memo.computed += 1
	return best_cost

static func _compact_stops_047(first_key: int, names: Array, memo: CompactMemo047) -> Array:
	var result: Array = []
	var key: int = memo.links[first_key]
	while key >= 0:
		# Slot number encodes absolute lap, tyre index, mask and stop count.
		var decoded: int = floori(float(key)/float(MAX_STOPS+1))
		var position: int = decoded >> 3
		var tyre_idx: int = (decoded >> 2) & 1
		result.append({"lap":position,"compound":str(names[tyre_idx])})
		key = memo.links[key]
	return result

static func _shared_memo(ctx: Dictionary) -> Dictionary:
	# byte-exact identity; no rounded floats and no approximate weather keys.
	# The first-stint prefix (which DOES depend on current wear) is deliberately
	# omitted: it is computed afresh for every call to optimize().
	var key: String = var_to_bytes([ctx["names"], ctx["prefixes"],
		ctx["required_mask"],ctx["start_lap"],ctx["remaining"],ctx["pit_loss"]]).hex_encode()
	if _shared_tail_memos.has(key):
		if Perf.enabled: Perf.count(&"strategy.memo_hit")
		_shared_tail_order.erase(key)
		_shared_tail_order.append(key)
		return _shared_tail_memos[key]
	if Perf.enabled: Perf.count(&"strategy.memo_miss")
	var table: Dictionary = {}
	_shared_tail_memos[key] = table
	_shared_tail_order.append(key)
	while _shared_tail_order.size() > MAX_SHARED_CONTEXTS:
		var gone: String = _shared_tail_order.pop_front()
		_shared_tail_memos.erase(gone)
		if Perf.enabled: Perf.count(&"strategy.memo_eviction")
	return table

static func _penalty(wear: float, cliff: float) -> float:
	return 0.11 * pow(wear / 35.0, 1.55) + 0.06 * pow(maxf(0.0, wear - cliff), 1.60)

static func _prefix(name: String, spec: Dictionary, initial_wear: float, remaining: int, rate: float) -> Array:
	var result: Array = [0.0]
	var total: float = 0.0
	for n in range(1, remaining + 1):
		var wear: float = initial_wear + float(n) * rate
		if wear > MAX_USABLE_WEAR:
			result.append(BIG_COST)
			continue
		total += float(spec.get("delta", 0.0)) + _penalty(wear, float(spec.get("cliff", 75.0)))
		result.append(total)
	return result

# Zero-wear prefix depends only on these exact numeric inputs.
# A longer curve is an exact prefix superset; operation order is unchanged.
# Always return a detached slice.
static func _fresh_prefix_047(name: String, spec: Dictionary, remaining: int, rate: float) -> Array:
	if not experimental_exact_prefix_cache_047 or remaining < 0 or remaining > MAX_PREFIX_LAPS_047:
		return _prefix(name, spec, 0.0, remaining, rate)
	var delta: float = float(spec.get("delta", 0.0))
	var cliff: float = float(spec.get("cliff", 75.0))
	if not is_finite(delta) or not is_finite(cliff) or not is_finite(rate):
		return _prefix(name, spec, 0.0, remaining, rate)
	var key: String = var_to_bytes([delta, cliff, rate]).hex_encode()
	var cached: Array = _prefix_cache_047.get(key, [])
	if cached.size() > remaining:
		_prefix_order_047.erase(key)
		_prefix_order_047.append(key)
		if Perf.enabled: Perf.count(&"strategy.prefix_hit")
		return cached.slice(0, remaining + 1)
	if Perf.enabled: Perf.count(&"strategy.prefix_miss")
	var fresh: Array = _prefix(name, spec, 0.0, remaining, rate)
	if _prefix_cache_047.has(key):
		_prefix_order_047.erase(key)
	_prefix_cache_047[key] = fresh
	_prefix_order_047.append(key)
	while _prefix_order_047.size() > MAX_PREFIX_CONTEXTS_047:
		var gone: String = _prefix_order_047.pop_front()
		_prefix_cache_047.erase(gone)
		if Perf.enabled: Perf.count(&"strategy.prefix_eviction")
	return fresh.slice(0, remaining + 1)

static func _tail(position: int, tyre_idx: int, mask: int, stops_done: int,
		ctx: Dictionary, memo: Dictionary) -> Dictionary:
	var key: int = (((position * 2 + tyre_idx) * 4 + mask) * (MAX_STOPS + 1) + stops_done)
	if memo.has(key):
		return memo[key]
	var remaining: int = int(ctx["remaining"]) - position
	var names: Array = ctx["names"]
	var name: String = str(names[tyre_idx])
	var prefixes: Dictionary = ctx["prefixes"]
	var prefix: Array = prefixes[name]
	var total_mask: int = int(ctx["required_mask"])
	var best: Dictionary = {"cost": BIG_COST, "stops": []}
	if remaining >= 0 and (mask & total_mask) == total_mask and float(prefix[remaining]) < BIG_COST:
		best = {"cost": float(prefix[remaining]), "stops": []}
	if stops_done >= MAX_STOPS:
		memo[key] = best
		return best
	# Candidate segments include only stint lengths which do not consume a tyre
	# beyond the modelled safe wear limit. One-lap changes are possible only when
	# needed, but the full pit-loss cost makes needless stops unattractive.
	for duration in range(1, remaining):
		var segment_cost: float = float(prefix[duration])
		if segment_cost >= BIG_COST:
			break
		for next_idx in range(names.size()):
			var next_mask: int = mask | (1 << next_idx)
			var next_result: Dictionary = _tail(position + duration, next_idx, next_mask,
				stops_done + 1, ctx, memo)
			var candidate: float = segment_cost + float(ctx["pit_loss"]) + float(next_result["cost"])
			if candidate < float(best["cost"]) - 0.00001:
				var sequence: Array = [{"lap": int(ctx["start_lap"]) + position + duration,
					"compound": str(names[next_idx])}]
				sequence.append_array(next_result["stops"])
				best = {"cost": candidate, "stops": sequence}
	memo[key] = best
	return best

static func optimize(car: Dictionary, race_laps: int, nominated: Array,
		specs: Dictionary, pit_loss: float) -> Dictionary:
	var names: Array = []
	for item in nominated:
		var compound: String = str(item)
		if compound not in ["Intermediário", "Chuva"] and specs.has(compound) and not names.has(compound):
			names.append(compound)
	if names.size() != 2:
		return {"valid": false}
	var current: String = str(car.get("tire", ""))
	if not names.has(current):
		return {"valid": false}
	var start_lap: int = maxi(0, int(car.get("laps_done", 0)))
	var remaining: int = race_laps - start_lap
	if remaining <= 0:
		return {"valid": false}
	var started := Perf.begin() if Perf.enabled else 0
	var phase_started := Perf.begin() if Perf.enabled else 0
	var pace: Dictionary = Rules.PACES.get(str(car.get("pace", "Normal")), Rules.PACES["Normal"])
	var multiplier: float = float(pace["wear"]) * maxf(0.7, float(car.get("track_wear_factor", 1.0)))
	var prefixes: Dictionary = {}
	var cross_ok: bool = experimental_cross_lap_047 and race_laps <= MAX_CROSS_LAPS_047 and is_finite(pit_loss)
	var cross_params: Array = []
	for item in names:
		var compound: String = str(item)
		var spec: Dictionary = specs[compound]
		var rate: float = Strategy._wear_per_lap(compound, spec, 0.0, multiplier, 1.0)
		prefixes[compound] = _fresh_prefix_047(compound, spec, remaining, rate) if experimental_exact_prefix_cache_047 else _prefix(compound, spec, 0.0, remaining, rate)
		if cross_ok:
			var delta: float = float(spec.get("delta",0.0))
			var cliff: float = float(spec.get("cliff",75.0))
			cross_ok = is_finite(delta) and is_finite(cliff) and is_finite(rate)
			cross_params.append([delta,cliff,rate])
	var current_spec: Dictionary = specs[current]
	var current_rate: float = Strategy._wear_per_lap(current, current_spec, 0.0, multiplier, 1.0)
	var first_prefix: Array = _prefix(current, current_spec,
		clampf(float(car.get("wear", 0.0)), 0.0, 100.0), remaining, current_rate)
	var mask: int = 0
	var used: Array = car.get("used_tires", [current])
	for idx in range(names.size()):
		if used.has(names[idx]) or current == names[idx]:
			mask |= (1 << idx)
	var was_wet: bool = used.has("Intermediário") or used.has("Chuva")
	var required_mask: int = 0 if was_wet else (1 << names.size()) - 1
	var ctx: Dictionary = {"names": names, "prefixes": prefixes, "required_mask": required_mask,
		"start_lap": start_lap, "remaining": remaining, "pit_loss": maxf(1.0, pit_loss)}
	var best: Dictionary = {"cost": BIG_COST, "stops": []}
	if (mask & required_mask) == required_mask and float(first_prefix[remaining]) < BIG_COST:
		best = {"cost": float(first_prefix[remaining]), "stops": []}
	if Perf.enabled: Perf.end(&"strategy.stint_prefix",phase_started)
	phase_started = Perf.begin() if Perf.enabled else 0
	var memo: Dictionary = {}
	var compact: CompactMemo047 = null
	var best_compact_key: int = -1
	var tail_origin: int = 0
	if cross_ok:
		var cross_key: String = var_to_bytes([names,cross_params,required_mask,race_laps,maxf(1.0,pit_loss)]).hex_encode()
		if experimental_compact_state_047:
			compact = _compact_memo_047(cross_key,race_laps)
		else:
			memo = _cross_memo_047(cross_key)
		# The original recurrence is unchanged. Interpret its position as
		# absolute lap; remaining = finish - absolute position, and recorded
		# stops = 0 + absolute position + duration. Every reachable suffix
		# is shorter than the freshly calculated local prefixes.
		ctx["start_lap"] = 0
		ctx["remaining"] = race_laps
		tail_origin = start_lap
	else:
		memo = _shared_memo(ctx)
	var old_size: int = (compact.computed if compact != null else memo.size()) if Perf.enabled else 0
	if Perf.enabled: Perf.end(&"strategy.stint_memo_lookup",phase_started)
	phase_started = Perf.begin() if Perf.enabled else 0
	for duration in range(1, remaining):
		var first_cost: float = float(first_prefix[duration])
		if first_cost >= BIG_COST:
			break
		for next_idx in range(names.size()):
			var next_mask: int = mask | (1 << next_idx)
			if compact != null:
				var tail_cost: float = _compact_tail_047(tail_origin+duration,next_idx,next_mask,1,ctx,compact)
				var cost: float = first_cost + maxf(1.0,pit_loss) + tail_cost
				if cost < float(best["cost"]) - 0.00001:
					best = {"cost":cost,"stops":[{"lap":start_lap+duration,"compound":str(names[next_idx])}]}
					best_compact_key = _compact_key_047(tail_origin+duration,next_idx,next_mask,1)
			else:
				var tail: Dictionary = _tail(tail_origin + duration, next_idx, next_mask, 1, ctx, memo)
				var cost: float = first_cost + maxf(1.0, pit_loss) + float(tail["cost"])
				if cost < float(best["cost"]) - 0.00001:
					var sequence: Array = [{"lap": start_lap + duration, "compound": str(names[next_idx])}]
					sequence.append_array(tail["stops"])
					best = {"cost": cost, "stops": sequence}
	if compact != null and best_compact_key >= 0:
		best["stops"].append_array(_compact_stops_047(best_compact_key,names,compact))
	if Perf.enabled:
		Perf.end(&"strategy.stint_search",phase_started)
		Perf.count(&"strategy.memo_new_states",(compact.computed if compact != null else memo.size())-old_size)
		Perf.end(&"strategy.stint_optimizer",started)
	if float(best["cost"]) >= BIG_COST:
		return {"valid": false}
	var chosen: Array = best["stops"]
	var first_stop: Dictionary = chosen[0] if not chosen.is_empty() else {}
	return {"valid": true, "pit_lap": int(first_stop.get("lap", 0)),
		"compound": str(first_stop.get("compound", current)),
		"stops": chosen.duplicate(true), "stop_count": chosen.size(),
		"requires_two_slicks": not was_wet,
		"estimated_cost": float(best["cost"])}
