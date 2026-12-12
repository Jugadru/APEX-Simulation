extends SceneTree
## APEX v9.15: bounded HUD-only track-catalog cache, live evidence and sport parity.
const Knowledge = preload("res://scripts/core/race_setup_track_knowledge_066914.gd")
const TrackDynamics = preload("res://scripts/core/race_track_dynamics.gd")
const Race = preload("res://scripts/race_engine.gd")
const Replay = preload("res://scripts/core/race_replay_0660.gd")
const Codec = preload("res://scripts/core/race_state_codec_0660.gd")
const NativeFixture047 = preload("res://tests/strategy_native_fixture_047.gd")
const RendererFixture047 = preload("res://tests/replay_renderer_fixture_047.gd")
const Stint = preload("res://scripts/core/race_stint_optimizer.gd")
const Perf = preload("res://scripts/debug/apex_perf_trace_0657.gd")
var checks: int = 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)
		printerr("PERFORMANCE_POLISH_066915_FAIL " + label)

func _run() -> void:
	var input: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	if not input is Dictionary:
		check(false, "official season data available")
		_finish()
		return
	var season: Dictionary = input
	var tracks: Array = season.get("tracks", [])
	check(tracks.size() == 20, "complete 20-circuit season")
	var original_stats: Dictionary = Knowledge.cache_stats()
	check(int(original_stats.get("catalog_loads", -1)) == 0,
		"fresh test process starts without preloaded UI catalog")

	# Exact source parity with legacy profile_for() for every known circuit.
	# No changes are made to RaceTrackDynamics, AI, physics or saved catalogue.
	var codes: Array[String] = []
	for t in tracks:
		var code: String = str(t.get("code", ""))
		codes.append(code)
		var original: Dictionary = TrackDynamics.profile_for(code)
		var accelerated: Dictionary = Knowledge._profile_cached(code)
		check(not original.is_empty() and original == accelerated,
			"cached factors match existing TrackDynamics for " + code)
	check(Knowledge.cache_stats().get("catalog_loads") == 1
		and Knowledge.cache_stats().get("profiles") == 20,
		"20 circuit queries require one catalog load, bounded to 20 profiles")

	var gbr: Dictionary = {}
	var ita: Dictionary = {}
	for t in tracks:
		if t.get("code") == "GBR":
			gbr = t
		elif t.get("code") == "ITA":
			ita = t
	check(not gbr.is_empty() and not ita.is_empty(), "GBR and ITA in real calendar")
	var dry: Dictionary = {"wetness_factor":0.02, "track_c":29.0}
	var storm: Dictionary = {"wetness_factor":0.83, "track_c":18.0}
	var booked: Dictionary = {"id":1, "wear":40.0, "tire":"Médio",
		"pit_scheduled_lap":21, "pit_request":false}
	var before: PackedByteArray = var_to_bytes([ita, dry, storm, booked])
	var calm: Dictionary = Knowledge.assess(ita,dry,booked,{"Engenheiro":3})
	var wet: Dictionary = Knowledge.assess(ita,storm,booked,{"Engenheiro":3})
	check(calm.get("setup_aero") == "BAIXA CARGA" and
		wet.get("setup_aero") == calm.get("setup_aero"),
		"baseline setup still uses same authoritative track profile")
	check(str(wet.get("wet_note","")).contains("83") and
		not str(calm.get("wet_note","")).contains("83"),
		"weather changes remain live after a cached circuit lookup")
	check(str(wet.get("car_note","")).contains("BOX V21") and
		not bool(wet.get("can_apply",true)),
		"scheduled V21 is always protected")
	var wear_changed: Dictionary = booked.duplicate(true)
	wear_changed["wear"] = 96.0
	var high_wear: Dictionary = Knowledge.assess(ita,storm,wear_changed)
	check(str(high_wear.get("car_note","")).contains("96%") and
		str(wet.get("car_note","")).contains("40%"),
		"driver wear never cached across calls or cars")
	check(wet.get("track_factors", {}) == TrackDynamics.profile_for("ITA"),
		"returned factors identical to uncached profile")
	var exposed_factors: Dictionary = wet["track_factors"]
	exposed_factors["abrasion"] = 9999.0
	check(float(Knowledge.assess(ita,storm).track_factors.abrasion) < 2.0,
		"mutating a result never corrupts the cached catalog")
	check(Knowledge._profile_cached("NOT_2012").is_empty() and
		Knowledge._profile_cached("").is_empty(),
		"missing circuits fail closed with no fabricated values")
	check(Knowledge.cache_stats().get("profiles") == 20,
		"invalid lookup does not grow cache")
	check(before == var_to_bytes([ita, dry, storm, booked]),
		"advice never mutates inputs")

	# Observed diagnostic: uncached JSON parse vs cached profile fetch for the
	# SAME queries. Do not gate machine-dependent timing or claim GPU/FPS gain.
	var repetitions: int = 600
	var start_uncached: int = Time.get_ticks_usec()
	for i in range(repetitions):
		TrackDynamics.profile_for(codes[i % codes.size()])
	var uncached_us: int = Time.get_ticks_usec() - start_uncached
	var start_cached: int = Time.get_ticks_usec()
	for i in range(repetitions):
		Knowledge._profile_cached(codes[i % codes.size()])
	var cached_us: int = Time.get_ticks_usec() - start_cached
	check(uncached_us > 0 and cached_us > 0, "benchmark measured both code paths")
	check(Knowledge.cache_stats().get("catalog_loads") == 1,
		"600 additional HUD-equivalent queries still consume zero catalog parses")
	print("PERFORMANCE_POLISH_066915_BENCH ", JSON.stringify({
		"iterations":repetitions,"uncached_us":uncached_us,
		"cached_us":cached_us,"ratio_observed":float(uncached_us) / maxf(1.0,float(cached_us)),
		"note":"Headless local CPU microbenchmark only; no guarantee of measured FPS improvement."}))

	var race = Race.new(season.teams,"Ferrari",6615,{},gbr,{})
	# Isolated exact-input cold/warm probe; no sporting change or timing threshold.
	var plan_car: Dictionary = race.player_cars()[0]
	var nominated: Array = race.available_pit_compounds()
	var plan_input: PackedByteArray = var_to_bytes([plan_car,nominated,race.tyre_specs])
	Stint._shared_tail_memos.clear()
	Stint._shared_tail_order.clear()
	var off_plan: Dictionary = Stint.optimize(plan_car,race.lap_count,nominated,race.tyre_specs,race.pit_loss)
	Stint._shared_tail_memos.clear()
	Stint._shared_tail_order.clear()
	Perf.reset()
	Perf.set_enabled(true)
	var cold_plan: Dictionary = Stint.optimize(plan_car,race.lap_count,nominated,race.tyre_specs,race.pit_loss)
	var cold: Dictionary = Perf.counters.duplicate()
	Perf.reset()
	var warm_plan: Dictionary = Stint.optimize(plan_car,race.lap_count,nominated,race.tyre_specs,race.pit_loss)
	var warm: Dictionary = Perf.counters.duplicate()
	var scopes_present: bool = Perf.sections.has(&"strategy.stint_search") and Perf.sections.has(&"strategy.stint_optimizer")
	Perf.set_enabled(false)
	Perf.reset()
	check(bool(off_plan.get("valid",false)) and var_to_bytes(off_plan)==var_to_bytes(cold_plan) and var_to_bytes(cold_plan)==var_to_bytes(warm_plan),"stint profiler off/cold/warm exact plan")
	check(int(cold.get(&"strategy.memo_miss",0))==1 and int(cold.get(&"strategy.memo_new_states",0))>0 and int(warm.get(&"strategy.memo_hit",0))==1 and int(warm.get(&"strategy.memo_new_states",-1))==0 and scopes_present,"stint exact cache diagnostic counters")
	check(plan_input==var_to_bytes([plan_car,nominated,race.tyre_specs]),"stint diagnostics preserve inputs")
	print("STRATEGY_COST_ATTRIBUTION_047_OBSERVED ",JSON.stringify({"cold":cold,"warm":warm}))
	_probe_prefix_cache_047(race, nominated)
	_probe_cross_lap_047(race, nominated)
	_probe_enabled_race_047(season.teams, ita)
	await _probe_native_fixture_047()
	await _probe_renderer_fixture_047()
	check(race.cars.size() == 24, "real grid of 24 drivers")
	var car: Dictionary = race.player_cars()[0]
	var car_id: int = int(car.get("id",-1))
	check(race.schedule_pit(car_id,str(race.available_pit_compounds()[1]),21),
		"real engine accepts manual V21")
	race.configure_weather("Chuva intensa")
	var snapshot_before: PackedByteArray = var_to_bytes(race.get_state_snapshot())
	var rng_before: int = race.rng.state
	for i in range(48):
		Knowledge.assess(race.track, race.weather_snapshot(),car,
			{"Engenheiro":i % 4})
	check(rng_before == race.rng.state
		and snapshot_before == var_to_bytes(race.get_state_snapshot()),
		"repeated advisor reads preserve live racing snapshot and RNG")
	check(int(car.get("pit_scheduled_lap",0)) == 21,
		"real engine's manual V21 protected across repeated advice")
	check(Knowledge.cache_stats().get("catalog_loads") == 1,
		"two different circuits share exactly one catalog load")
	check(Replay.SIMULATION_REVISION in ["023_overtaking_intelligence_v1", "024_race_start_spatial_v1", "025_competitive_grid_start_v1", "026_competitive_traffic_v1", "027_race_traffic_hotfix_v1", "028_racing_line_v1", "029_racing_line_following_v1", "030_racing_line_completion_v1", "031_independent_racecraft_v1", "032_aero_wake_v1", "033_aero_wake_source_v2", "034_aero_traffic_stability_v1", "035_aero_wet_line_v1", "036_tactical_coordination_v1", "037_corner_battle_v1", "038_driver_traffic_v2", "039_traffic_pack_v1", "040_driver_error_recovery_v1", "041_longitudinal_physics_v1", "046_overtaking_preparation_v1", "047_braking_intelligence_v1"]
		and Replay.PRE_START20_SIMULATION_REVISION == "023_overtaking_intelligence_v1",
		"9.15 performance-only logic preserves 023 after 9.17 revision")

	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_race()
	await process_frame
	var hud = game.race_hud_0620
	hud._open_window("engineer")
	await process_frame
	hud._update_engineer_reports()
	check(hud.engineer_cards.size() == 2, "two native engineer HUD cards")
	var initial_loads: int = int(Knowledge.cache_stats().catalog_loads)
	for frame in range(30):
		hud._update_engineer_reports()
	check(int(Knowledge.cache_stats().catalog_loads) == initial_loads,
		"30 real HUD updates do not reread the 2012 JSON")
	for card in hud.engineer_cards:
		check(card.has("ask_track")
			and str(card.evidence.text).contains("SETUP 9.14"),
			"setup question and track assessment remain in existing HUD")
	var ui_car: Dictionary = game.race.player_cars()[0]
	var ui_id: int = int(ui_car["id"])
	var ui_rng: int = game.race.rng.state
	var ui_pit: int = int(ui_car.get("pit_scheduled_lap",0))
	hud._engineer_ask(ui_id, "setup")
	check(str(hud.engineer_radio_answers.get(ui_id,"")).contains("SETUP/PISTA 9.14"),
		"original setup question text and behavior unchanged")
	check(game.race.rng.state == ui_rng and
		int(ui_car.get("pit_scheduled_lap",0)) == ui_pit,
		"UI cannot cause sporting commands through profile cache")
	game.queue_free()
	await process_frame
	_finish()

func _probe_prefix_cache_047(race, nominated: Array) -> void:
	check(not Stint.experimental_exact_prefix_cache_047, "prefix experiment defaults off")
	Stint.clear_prefix_cache_047()
	var car: Dictionary = race.player_cars()[0].duplicate(true)
	var specs: Dictionary = race.tyre_specs.duplicate(true)
	var name: String = str(car.get("tire",""))
	var spec: Dictionary = specs[name]
	var baseline: Array = Stint._prefix(name,spec,0.0,53,2.1)
	Stint.experimental_exact_prefix_cache_047 = true
	Perf.reset()
	Perf.set_enabled(true)
	var first: Array = Stint._fresh_prefix_047(name,spec,53,2.1)
	var shorter: Array = Stint._fresh_prefix_047(name,spec,37,2.1)
	check(var_to_bytes(first)==var_to_bytes(baseline) and var_to_bytes(shorter)==var_to_bytes(Stint._prefix(name,spec,0.0,37,2.1)), "prefix exact bytes across horizons")
	first[1] = -12345.0
	check(var_to_bytes(Stint._fresh_prefix_047(name,spec,53,2.1))==var_to_bytes(baseline),"returned prefix is detached")
	check(var_to_bytes(Stint._fresh_prefix_047(name,spec,70,2.1))==var_to_bytes(Stint._prefix(name,spec,0.0,70,2.1)), "prefix growth exact")
	var changed: Dictionary = spec.duplicate(true)
	changed["delta"] = float(spec.get("delta",0.0)) + 0.001
	check(var_to_bytes(Stint._fresh_prefix_047(name,changed,37,2.1))==var_to_bytes(Stint._prefix(name,changed,0.0,37,2.1)), "delta invalidates prefix")
	changed = spec.duplicate(true)
	changed["cliff"] = float(spec.get("cliff",75.0)) - 3.0
	check(var_to_bytes(Stint._fresh_prefix_047(name,changed,37,2.1))==var_to_bytes(Stint._prefix(name,changed,0.0,37,2.1)), "cliff invalidates prefix")
	check(var_to_bytes(Stint._fresh_prefix_047(name,spec,37,2.1001))==var_to_bytes(Stint._prefix(name,spec,0.0,37,2.1001)), "rate invalidates prefix without rounding")
	var count_before: int = Stint._prefix_cache_047.size()
	check(var_to_bytes(Stint._fresh_prefix_047(name,spec,129,2.1))==var_to_bytes(Stint._prefix(name,spec,0.0,129,2.1)) and Stint._prefix_cache_047.size()==count_before,"oversize falls back without storing")
	for i in range(Stint.MAX_PREFIX_CONTEXTS_047+1):
		var rate: float = 3.0 + float(i)*0.01
		check(var_to_bytes(Stint._fresh_prefix_047(name,spec,15,rate))==var_to_bytes(Stint._prefix(name,spec,0.0,15,rate)), "prefix eviction sequence exact")
	check(Stint._prefix_cache_047.size()==Stint.MAX_PREFIX_CONTEXTS_047 and Stint._prefix_order_047.size()==Stint.MAX_PREFIX_CONTEXTS_047 and int(Perf.counters.get(&"strategy.prefix_eviction",0))>0,"prefix cache bounded and evicts")
	var counters: Dictionary = Perf.counters.duplicate()
	check(int(counters.get(&"strategy.prefix_hit",0))>=2 and int(counters.get(&"strategy.prefix_miss",0))>0,"prefix cache actual reuse")
	Perf.set_enabled(false)
	Perf.reset()
	var cases: Array = []
	for i in range(12):
		var row: Dictionary = car.duplicate(true)
		row["laps_done"] = i*3
		row["wear"] = float(i*7)
		row["track_wear_factor"] = 1.0 if i<8 else 1.125
		if i%3==1: row["used_tires"] = [name,"Intermediário"]
		elif i%3==2: row["used_tires"] = nominated.duplicate()
		cases.append(row)
	var original_inputs: PackedByteArray = var_to_bytes([cases,nominated,specs])
	var control: Array = []
	Stint.experimental_exact_prefix_cache_047 = false
	Stint._shared_tail_memos.clear()
	Stint._shared_tail_order.clear()
	var control_start: int = Time.get_ticks_usec()
	for row in cases:
		control.append(Stint.optimize(row,race.lap_count,nominated,specs,race.pit_loss))
	var control_us: int = Time.get_ticks_usec()-control_start
	Stint.experimental_exact_prefix_cache_047 = true
	Stint.clear_prefix_cache_047()
	Stint._shared_tail_memos.clear()
	Stint._shared_tail_order.clear()
	var candidate: Array = []
	var candidate_start: int = Time.get_ticks_usec()
	for row in cases:
		candidate.append(Stint.optimize(row,race.lap_count,nominated,specs,race.pit_loss))
	var candidate_us: int = Time.get_ticks_usec()-candidate_start
	check(var_to_bytes(control)==var_to_bytes(candidate),"prefix cache exact whole-distance plans")
	check(original_inputs==var_to_bytes([cases,nominated,specs]),"prefix candidate preserves all inputs")
	check(bool(control[0].get("valid",false)),"prefix control valid initial plan")
	print("STRATEGY_PREFIX_CACHE_047_OBSERVED ",JSON.stringify({"cases":cases.size(),"control_us":control_us,"candidate_us":candidate_us,"diagnostic_counters":counters,"note":"single headless sequence; not FPS or performance acceptance"}))
	Stint.experimental_exact_prefix_cache_047 = false
	Stint.clear_prefix_cache_047()
	Stint._shared_tail_memos.clear()
	Stint._shared_tail_order.clear()
	check(Stint._prefix_cache_047.is_empty() and Stint._prefix_order_047.is_empty(),"prefix reset and rollback")

func _probe_cross_lap_047(race, nominated: Array) -> void:
	check(not Stint.experimental_cross_lap_047,"cross-lap defaults off")
	var car: Dictionary = race.player_cars()[0].duplicate(true)
	var specs: Dictionary = race.tyre_specs.duplicate(true)
	var name: String = str(car.get("tire",""))
	var cases: Array = []
	# Repeated dry laps then reverse seeks, changed wear and regulatory masks.
	for lap in [0,1,2,3,4,5,6,7,8,9,3,0,17,30,48,51]:
		var row: Dictionary = car.duplicate(true)
		row["laps_done"] = lap
		row["wear"] = float(lap%13)*4.0
		row["track_wear_factor"] = 1.0
		cases.append({"car":row,"specs":specs,"names":nominated,"laps":race.lap_count,"loss":race.pit_loss})
	for i in range(7):
		var row: Dictionary = car.duplicate(true)
		row["laps_done"] = 5
		row["track_wear_factor"] = 1.0
		var spec_copy: Dictionary = specs.duplicate(true)
		var ordered: Array = nominated.duplicate()
		var loss: float = race.pit_loss
		var laps: int = race.lap_count
		match i:
			0: row["used_tires"] = [name,"Intermediário"]
			1: row["used_tires"] = nominated.duplicate()
			2: row["track_wear_factor"] = 1.125
			3: loss += 0.01
			4: spec_copy[name]["cliff"] = float(specs[name].get("cliff",75.0))-0.1
			5: ordered.reverse()
			6: laps += 1
		cases.append({"car":row,"specs":spec_copy,"names":ordered,"laps":laps,"loss":loss})
	var inputs: PackedByteArray = var_to_bytes(cases)
	var reference: PackedByteArray = PackedByteArray()
	var control_times: Array = []
	var cross_times: Array = []
	var control_counts: Array = []
	var cross_counts: Array = []
	# Alternate order across three paired observations; prefix option held
	# constant and all tables start cold each time. Timings are diagnostic.
	Stint.experimental_exact_prefix_cache_047 = true
	for round_id in range(3):
		for enabled in ([false,true] if round_id%2==0 else [true,false]):
			Stint.experimental_cross_lap_047 = enabled
			Stint.clear_cross_cache_047()
			Stint.clear_prefix_cache_047()
			Stint._shared_tail_memos.clear()
			Stint._shared_tail_order.clear()
			Perf.reset()
			Perf.set_enabled(true)
			var result: Array = []
			var start: int = Time.get_ticks_usec()
			for item in cases:
				result.append(Stint.optimize(item.car,item.laps,item.names,item.specs,item.loss))
			var elapsed: int = Time.get_ticks_usec()-start
			var counters: Dictionary = Perf.counters.duplicate()
			Perf.set_enabled(false)
			Perf.reset()
			if reference.is_empty(): reference = var_to_bytes(result)
			check(var_to_bytes(result)==reference,"cross-lap exact entire plans including absolute stop laps")
			check(bool(result[0].get("valid",false)),"cross-lap initial plan valid")
			if enabled:
				cross_times.append(elapsed)
				cross_counts.append(counters)
				check(int(counters.get(&"strategy.cross_hit",0))>0,"actual cross-context reuse")
				check(Stint._cross_memos_047.size()<=Stint.MAX_CROSS_CONTEXTS_047,"cross cache bounded")
			else:
				control_times.append(elapsed)
				control_counts.append(counters)
				check(Stint._cross_memos_047.is_empty(),"disabled cross path does not populate cache")
	check(var_to_bytes(cases)==inputs,"cross-lap preserves inputs")
	for i in range(3):
		check(int(cross_counts[i].get(&"strategy.memo_new_states",0))<int(control_counts[i].get(&"strategy.memo_new_states",0)),"cross-lap avoids new states in repeated horizon fixture")
	Stint.experimental_cross_lap_047 = true
	Stint.clear_cross_cache_047()
	# Force distinct small contexts to exercise LRU, then compare after eviction.
	var short_car: Dictionary = car.duplicate(true)
	short_car["laps_done"] = 4
	var short_ref: Dictionary = Stint.optimize(short_car,8,nominated,specs,20.0)
	for i in range(Stint.MAX_CROSS_CONTEXTS_047+1):
		Stint.optimize(short_car,8,nominated,specs,21.0+float(i))
	check(Stint._cross_memos_047.size()==Stint.MAX_CROSS_CONTEXTS_047 and Stint._cross_order_047.size()==Stint.MAX_CROSS_CONTEXTS_047,"cross LRU evicts")
	check(var_to_bytes(Stint.optimize(short_car,8,nominated,specs,20.0))==var_to_bytes(short_ref),"exact recomputation after eviction")
	short_car["laps_done"] = 127
	var order_before: PackedByteArray = var_to_bytes(Stint._cross_order_047)
	var oversize: Dictionary = Stint.optimize(short_car,129,nominated,specs,20.0)
	check(var_to_bytes(Stint._cross_order_047)==order_before,"oversize bypasses cross cache")
	Stint.experimental_cross_lap_047 = false
	check(var_to_bytes(oversize)==var_to_bytes(Stint.optimize(short_car,129,nominated,specs,20.0)),"oversize fallback exact")
	Stint.experimental_exact_prefix_cache_047 = false
	Stint.clear_cross_cache_047()
	Stint.clear_prefix_cache_047()
	Stint._shared_tail_memos.clear()
	Stint._shared_tail_order.clear()
	check(Stint._cross_memos_047.is_empty() and Stint._cross_order_047.is_empty(),"cross rollback")
	print("STRATEGY_CROSS_LAP_047_OBSERVED ",JSON.stringify({"cases":cases.size(),"control_us":control_times,"cross_us":cross_times,"control_counters":control_counts,"cross_counters":cross_counts,"note":"paired instrumented headless plan fixture; not physical FPS"}))
	_probe_compact_047(cases)
	_probe_retention_047(cases[0])

func _reset_strategy_experiments_047() -> void:
	Stint.experimental_adaptive_retention_047 = false
	Stint.experimental_compact_state_047 = false
	Stint.experimental_cross_lap_047 = false
	Stint.experimental_exact_prefix_cache_047 = false
	Stint.clear_compact_cache_047()
	Stint.clear_cross_cache_047()
	Stint.clear_prefix_cache_047()
	Stint._shared_tail_memos.clear()
	Stint._shared_tail_order.clear()
	Perf.set_enabled(false)
	Perf.reset()

func _probe_compact_047(cases: Array) -> void:
	check(not Stint.experimental_compact_state_047,"compact defaults off")
	var original_inputs: PackedByteArray = var_to_bytes(cases)
	var reference := PackedByteArray()
	var control_times: Array = []
	var candidate_times: Array = []
	var control_states: Array = []
	var candidate_states: Array = []
	var max_payload: int = 0
	for repeat_id in range(3):
		for enabled in ([false,true] if repeat_id%2==0 else [true,false]):
			_reset_strategy_experiments_047()
			Stint.experimental_cross_lap_047 = true
			Stint.experimental_exact_prefix_cache_047 = true
			Stint.experimental_compact_state_047 = enabled
			Perf.set_enabled(true)
			var plans: Array = []
			var started: int = Time.get_ticks_usec()
			for row in cases:
				plans.append(Stint.optimize(row.car,row.laps,row.names,row.specs,row.loss))
			var elapsed: int = Time.get_ticks_usec()-started
			var states: int = int(Perf.counters.get(&"strategy.memo_new_states",0))
			Perf.set_enabled(false)
			if reference.is_empty(): reference = var_to_bytes(plans)
			check(var_to_bytes(plans)==reference,"compact exact serialized plans")
			check(states>0 and bool(plans[0].get("valid",false)),"compact workload actually searched")
			if enabled:
				candidate_times.append(elapsed)
				candidate_states.append(states)
				var payload: int = 0
				for memo in Stint._compact_memos_047.values():
					payload += memo.costs.size()*8 + memo.links.size()*4
					check(memo.costs.size()==memo.links.size() and memo.computed<=memo.links.size(),"compact table dimensions")
				max_payload = maxi(max_payload,payload)
				check(payload>0 and payload<=8*129*48*12 and Stint._cross_memos_047.is_empty(),"compact payload bounded and separate")
				var first: Dictionary = plans[0]
				var first_bytes: PackedByteArray = var_to_bytes(first)
				first["estimated_cost"] = -777.0
				if not first["stops"].is_empty(): first["stops"][0]["lap"] = -1
				var row: Dictionary = cases[0]
				check(var_to_bytes(Stint.optimize(row.car,row.laps,row.names,row.specs,row.loss))==first_bytes,"compact result cannot mutate cached stops")
			else:
				control_times.append(elapsed)
				control_states.append(states)
				check(Stint._compact_memos_047.is_empty(),"disabled compact stays empty")
	check(control_states==candidate_states,"compact same calculated state count")
	check(var_to_bytes(cases)==original_inputs,"compact input independence")
	_reset_strategy_experiments_047()
	Stint.experimental_compact_state_047 = true
	Stint.experimental_cross_lap_047 = true
	var row: Dictionary = cases[0]
	var short_car: Dictionary = row.car.duplicate(true)
	short_car["laps_done"] = 4
	var exact: Dictionary = Stint.optimize(short_car,8,row.names,row.specs,20.0)
	for i in range(Stint.MAX_CROSS_CONTEXTS_047+1):
		Stint.optimize(short_car,8,row.names,row.specs,21.0+float(i))
	check(Stint._compact_memos_047.size()==Stint.MAX_CROSS_CONTEXTS_047 and Stint._compact_order_047.size()==Stint.MAX_CROSS_CONTEXTS_047,"compact LRU limit")
	check(var_to_bytes(exact)==var_to_bytes(Stint.optimize(short_car,8,row.names,row.specs,20.0)),"compact eviction recomputation")
	short_car["laps_done"] = 127
	var order_before: PackedByteArray = var_to_bytes(Stint._compact_order_047)
	var oversized: Dictionary = Stint.optimize(short_car,129,row.names,row.specs,20.0)
	check(var_to_bytes(Stint._compact_order_047)==order_before,"compact oversized bypass")
	Stint.experimental_compact_state_047 = false
	check(var_to_bytes(oversized)==var_to_bytes(Stint.optimize(short_car,129,row.names,row.specs,20.0)),"compact oversized exact fallback")
	_reset_strategy_experiments_047()
	check(Stint._compact_memos_047.is_empty() and Stint._compact_order_047.is_empty(),"compact rollback")
	print("STRATEGY_COMPACT_047_OBSERVED ",JSON.stringify({"cases":cases.size(),"control_us":control_times,"compact_us":candidate_times,"control_states":control_states,"compact_states":candidate_states,"peak_dense_payload_bytes":max_payload,"note":"instrumented headless fixture; payload excludes object overhead and other caches"}))

func _probe_retention_047(row: Dictionary) -> void:
	check(not Stint.experimental_adaptive_retention_047,"retention defaults off")
	# Three traces: stable working set, recurring hot contexts interleaved
	# with one-off contexts, and a phase change replacing the hot set.
	var traces: Array = [
		[0,1,2,3,0,1,2,3,0,1,2,3],
		[0,1,2,3,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0,1,2,3,16,17,18,19,20,21,22,23,0,1,2,3],
		[0,1,2,3,0,1,2,3,4,5,6,7,4,5,6,7,8,9,10,11,12,13,14,15,4,5,6,7]
	]
	var car: Dictionary = row.car.duplicate(true)
	car["laps_done"] = 4
	car["wear"] = 0.0
	var input_bytes: PackedByteArray = var_to_bytes([car,row])
	var results: Array = []
	for trace_id in range(traces.size()):
		var reference := PackedByteArray()
		var observations: Array = []
		for enabled in [false,true]:
			_reset_strategy_experiments_047()
			Stint.experimental_cross_lap_047 = true
			Stint.experimental_compact_state_047 = true
			Stint.experimental_adaptive_retention_047 = enabled
			Perf.set_enabled(true)
			var plans: Array = []
			var bounded: bool = true
			var start: int = Time.get_ticks_usec()
			for identity in traces[trace_id]:
				plans.append(Stint.optimize(car,24,row.names,row.specs,12.0+float(identity)))
				bounded = bounded and Stint._compact_memos_047.size()<=Stint.MAX_CROSS_CONTEXTS_047 and Stint._compact_order_047.size()==Stint._compact_memos_047.size() and Stint._compact_protected_047.size()<=Stint.MAX_PROTECTED_CONTEXTS_047
				for key in Stint._compact_protected_047:
					bounded = bounded and Stint._compact_memos_047.has(key)
			var elapsed: int = Time.get_ticks_usec()-start
			var counters: Dictionary = Perf.counters.duplicate()
			Perf.set_enabled(false)
			check(bounded,"retention bounded at every lookup "+str(trace_id))
			check(bool(plans[0].get("valid",false)),"retention trace searches valid plan")
			if enabled:
				check(var_to_bytes(plans)==reference,"retention exact plans "+str(trace_id))
			else:
				reference = var_to_bytes(plans)
				check(Stint._compact_protected_047.is_empty(),"LRU has no protected metadata")
			observations.append({"adaptive":enabled,"us":elapsed,"counters":counters})
		var lru: Dictionary = observations[0].counters
		var adaptive: Dictionary = observations[1].counters
		if trace_id==0:
			check(int(lru.get(&"strategy.memo_new_states",0))==int(adaptive.get(&"strategy.memo_new_states",0)),"stable trace retains equal work")
		if trace_id==1:
			check(int(adaptive.get(&"strategy.memo_new_states",0))<int(lru.get(&"strategy.memo_new_states",0)) and int(adaptive.get(&"strategy.retention_protected_skip",0))>0,"scan resistance avoids recomputation")
		if trace_id==2:
			check(int(adaptive.get(&"strategy.retention_demotion",0))>0,"phase change demotes old contexts")
		results.append({"trace":trace_id,"queries":traces[trace_id].size(),"observations":observations})
	check(var_to_bytes([car,row])==input_bytes,"retention preserves inputs")
	Stint.experimental_adaptive_retention_047 = false
	var original: Dictionary = Stint.optimize(car,24,row.names,row.specs,12.0)
	check(Stint._compact_protected_047.is_empty(),"live switch back to LRU clears metadata")
	Stint.clear_compact_cache_047()
	check(var_to_bytes(original)==var_to_bytes(Stint.optimize(car,24,row.names,row.specs,12.0)),"retention live rollback exact")
	_reset_strategy_experiments_047()
	check(Stint._compact_protected_047.is_empty() and Stint._compact_memos_047.is_empty(),"retention reset")
	print("STRATEGY_RETENTION_047_OBSERVED ",JSON.stringify(results))

func _probe_enabled_race_047(teams: Array, track: Dictionary) -> void:
	# Actual dry Monza replay kernel, same-host A/B, not the external physical
	# fixture or an official full-distance equivalence claim.
	var reference := PackedByteArray()
	var observations: Array = []
	for mode in [0,1,2]:
		_reset_strategy_experiments_047()
		var enabled: bool = mode>0
		Stint.experimental_exact_prefix_cache_047 = enabled
		Stint.experimental_cross_lap_047 = enabled
		Stint.experimental_compact_state_047 = enabled
		Stint.experimental_adaptive_retention_047 = mode==2
		Perf.set_enabled(true)
		var engine = Race.new(teams.duplicate(true),"Ferrari",660,{},track.duplicate(true),{})
		engine.configure_weather("Seco")
		var session = Replay.new()
		session.attach(engine)
		var driver_id: int = int(engine.player_cars()[0].id)
		check(session.enqueue("set_pace",[driver_id,"Atacar"],3),"dry replay pace command")
		var ok: bool = true
		for i in range(640):
			if not session.step_tick():
				ok = false
				break
		check(ok and session.tick==640 and session.hashes.size()==640 and engine.cars.size()==24,"dry Monza actual 640 ticks")
		check(session.cursor==1,"dry Monza command consumed")
		var hashes: PackedByteArray = var_to_bytes(session.hashes)
		var counters: Dictionary = Perf.counters.duplicate()
		Perf.set_enabled(false)
		if not enabled:
			reference = hashes
		else:
			check(hashes==reference,"all 640 dry Monza sporting hashes exact")
			check(not Stint._compact_memos_047.is_empty() and int(counters.get(&"strategy.cross_miss",0))>0,"dry race exercised compact path")
			var viewer = Replay.new()
			var loaded: bool = viewer.load_data(session.export_data())
			check(loaded,"compact dry replay import")
			if loaded:
				for target in [446,502,121,640]:
					var sought: bool = viewer.seek(target)
					check(sought and Codec.sporting_hash(viewer.race,viewer.policy)==session.hashes[target-1],"compact dry seek "+str(target))
		observations.append({"enabled":enabled,"adaptive":mode==2,"ticks":session.tick,"counters":counters})
	_reset_strategy_experiments_047()
	print("STRATEGY_ENABLED_RACE_047_OBSERVED ",JSON.stringify(observations))

func _probe_native_fixture_047() -> void:
	var reference: Dictionary = {}
	for variant in ["control","adaptive"]:
		var fixture=NativeFixture047.new()
		root.add_child(fixture)
		var report: Dictionary=await fixture.run(variant,false,false,144)
		fixture.queue_free()
		await process_frame
		check(not report.has("error"),"native fixture smoke "+variant+" "+str(report.get("error","")))
		if report.has("error"): return
		check(report.hashes.size()==144 and report.official_prefix_checked==144 and report.sync_mismatches==0,"native fixture official prefix and handoff")
		check(report.schema==3 and report.pipeline_baseline.is_empty() and report.pipeline_samples.is_empty() and report.first_draw_profile.is_empty() and report.spike_rows.is_empty(),"unprofiled native fixture does not sample graphics counters")
		if variant=="control":
			reference=report
		else:
			check(report.hashes==reference.hashes and report.initial_hash==reference.initial_hash and report.command_hash==reference.command_hash,"native fixture A/B exact official prefix")
			check(report.compact_exercised,"native fixture positive compact exercise")
		print("STRATEGY_NATIVE_FIXTURE_047_SMOKE ",JSON.stringify({"variant":variant,"ticks":report.observed_ticks,"official_prefix_checked":report.official_prefix_checked,"mode":report.mode}))
	check(not Stint.experimental_adaptive_retention_047 and not Stint.experimental_compact_state_047,"native fixture options reset")

func _probe_renderer_fixture_047() -> void:
	var valid_hold: Dictionary={"host_processing":false,"race_running":false,"same_session":true,
		"tick":640,"cursor":2,"root_size":[1920,1080],"world_size":[1920,1080],
		"world_visible":true,"game_visible":true,"render_mode":1,"model_count":24}
	check(RendererFixture047.inspection_violations(valid_hold,640).is_empty(),"inspection invariant classifier accepts exact state")
	var mutations: Dictionary={"host_processing":true,"race_running":true,"same_session":false,"tick":641,
		"cursor":3,"root_size":[1600,900],"world_size":[1600,900],"world_visible":false,
		"game_visible":false,"render_mode":0,"model_count":23}
	for key in mutations:
		var invalid_hold: Dictionary=valid_hold.duplicate(true)
		invalid_hold[key]=mutations[key]
		check(RendererFixture047.inspection_violations(invalid_hold,640)==[key],"inspection classifier rejects "+str(key))
	var missing_hold: Dictionary=valid_hold.duplicate(true)
	missing_hold.erase("tick")
	check(RendererFixture047.inspection_violations(missing_hold,640)==["tick"],"inspection classifier rejects missing state")
	var fixture=RendererFixture047.new()
	root.add_child(fixture)
	var report: Dictionary=await fixture.run_renderer(false,144)
	fixture.queue_free()
	await process_frame
	check(not report.has("error"),"renderer trace headless smoke "+str(report.get("error","")))
	if report.has("error"): return
	check(report.official_prefix_checked==144 and report.sporting_hashes.size()==144 and report.frozen_tick==144 and report.commands_consumed==2,"renderer canonical trace and frozen sporting endpoint")
	check(report.simulation_tick_us.size()==144 and report.capture_us.size()==144 and report.renderer_update_us.size()==144,"renderer fixed workload coverage")
	check(report.draw_rows.is_empty() and report.mode=="headless_smoke" and report.models_after_playback==24,"renderer smoke does not claim physical draws")
	check(report.inspection.is_empty(),"ordinary renderer smoke has no inspection hold")
	check(report.trace_sha256.length()==64 and report.trace_bytes>0 and report.pose_digest.length()==64,"renderer detached trace and pose receipts")
	var phase_names: Array=[]
	var ordered: bool=true
	var prior_ms: int=-1
	var prior_us: int=-1
	for marker in report.phase_markers:
		phase_names.append(marker.name)
		ordered=ordered and int(marker.uptime_ms)>=0 and int(marker.uptime_ms)>=prior_ms and int(marker.ticks_usec)>=prior_us
		prior_ms=int(marker.uptime_ms)
		prior_us=int(marker.ticks_usec)
	check(report.schema==2 and ordered and phase_names==["setup","capture","trace_validation","playback","first_update_done","first_iteration_done","iteration27_done","playback_done"],"renderer phase clock markers and order")
	check(not Stint.experimental_compact_state_047 and not Stint.experimental_adaptive_retention_047,"renderer experimental flags reset")
	print("RENDERER_047_SMOKE ",JSON.stringify({"ticks":report.ticks,"trace_sha256":report.trace_sha256,"frozen_tick":report.frozen_tick,"models":report.models_after_playback,"mode":report.mode}))

func _finish() -> void:
	if failures.is_empty():
		print("PERFORMANCE_POLISH_066915_PASS checks=%d catalog_loads=%d" % [
			checks,int(Knowledge.cache_stats().catalog_loads)])
	else:
		for error in failures:
			printerr("FAIL " + error)
	quit(0 if failures.is_empty() else 1)
