extends "res://tests/strategy_native_fixture_047.gd"
# Fixed-tick visual trace, separate from the live scheduler benchmark.
# The trace is generated before playback; no replay seek/step during drawing.
const DRAW_DELTA := 1.0/30.0
var phase_markers: Array = []

# Linux /proc/uptime shares the boot-time domain, with centisecond resolution.
func mark_phase(label: String) -> void:
	phase_markers.append({"name":label,"uptime_ms":uptime_ms(),"ticks_usec":Time.get_ticks_usec()})

const INSPECTION_TARGETS := [1,21,66,285,446]
const INSPECTION_SECONDS := 25.0

# Keep the original exact viewport and sporting gates. Report each failed
# invariant separately rather than guessing which member of a compound failed.
static func inspection_violations(state: Dictionary, limit: int) -> Array:
	var expected: Dictionary={"host_processing":false,"race_running":false,"same_session":true,
		"tick":limit,"cursor":2,"root_size":[1920,1080],"world_size":[1920,1080],
		"world_visible":true,"game_visible":true,"render_mode":1,"model_count":24}
	var failures: Array=[]
	for key in expected:
		if state.get(key)!=expected[key]:
			failures.append(key)
	return failures

func inspection_state(tree: SceneTree, session) -> Dictionary:
	return {"host_processing":host.is_processing(),"race_running":host.race.running,
		"same_session":host.replay_session==session,"tick":session.tick,"cursor":session.cursor,
		"root_size":[tree.root.size.x,tree.root.size.y],"world_size":[host.world_viewport.size.x,host.world_viewport.size.y],
		"world_visible":host.world_container.is_visible_in_tree(),"game_visible":host.game_root.is_visible_in_tree(),
		"render_mode":host.render_mode,"model_count":host.world_view.live_cars.size()}

func inspection_failure(state: Dictionary, failures: Array, snapshot: int, elapsed: int, held_draws: int) -> Dictionary:
	var diagnostic: Dictionary={"snapshot":snapshot,"elapsed_us":elapsed,"held_draws":held_draws,
		"violations":failures,"observed":state}
	printerr("RENDERDOC_047_DIAGNOSTIC ",JSON.stringify(diagnostic))
	return {"error":"inspection state changed: "+str(failures),"diagnostic":diagnostic}

func run_renderer(render: bool, limit: int, inspection_target: int=0) -> Dictionary:
	if inspection_target!=0 and (not render or not inspection_target in INSPECTION_TARGETS or OS.get_environment("APEX_RENDERDOC_APPROVED")!="1"):
		return {"error":"invalid or unapproved capture target"}
	if limit!=(640 if render else 144) or render==(DisplayServer.get_name().to_lower()=="headless"):
		return {"error":"renderer fixture mode or bound"}
	if render and OS.get_environment("APEX_RENDERER_BENCH_APPROVED")!="1":
		return {"error":"explicit idle approval required"}
	var version: Dictionary=Engine.get_version_info()
	if int(version.major)!=4 or int(version.minor)!=7 or int(version.patch)!=2:
		return {"error":"Godot 4.7.2 required"}
	if render and (RenderingServer.get_current_rendering_method()!="forward_plus" or not RenderingServer.get_video_adapter_name().to_lower().contains("gtx 1650")):
		return {"error":"GTX 1650 Forward+ required"}
	mark_phase("setup")
	var prepared: Dictionary=await prepare_case("control",render,false)
	if prepared.has("error"): return await _finish_result(prepared)
	var tree: SceneTree=get_tree()
	var session=host.replay_session
	if session.tick!=0 or host.is_processing():
		return await _finish_result({"error":"initial tick or scheduler active"})
	var trace: Array=[]
	var tick_us: Array=[]
	var capture_us: Array=[]
	mark_phase("capture")
	var capture_start: int=Time.get_ticks_usec()
	host.presentation.reset()
	host.presentation.capture_completed_tick(host.race.cars)
	for i in range(limit):
		var start: int=Time.get_ticks_usec()
		if not session.step_tick():
			return await _finish_result({"error":"trace sporting tick failed"})
		tick_us.append(Time.get_ticks_usec()-start)
		start=Time.get_ticks_usec()
		host._observe_live_tick(host.race)
		var cars: Array=host.presentation.build(host.race.cars,host.selected_team,host.map_view,DRAW_DELTA,true,1.0)
		if cars.size()!=24: return await _finish_result({"error":"trace car count"})
		trace.append(cars)
		capture_us.append(Time.get_ticks_usec()-start)
		if Time.get_ticks_usec()-capture_start>MAX_WALL_USEC:
			return await _finish_result({"error":"trace deadline"})
	var capture_elapsed: int=Time.get_ticks_usec()-capture_start
	mark_phase("trace_validation")
	if session.tick!=limit or session.cursor!=2 or session.hashes.size()!=limit or Array(session.hashes).slice(0,144)!=EXPECTED_PREFIX or Codec.digest(host.race.racing_line_profile)!="19973693316d3a3f131efcb3ca57cd46ec6b68d9dfb616a3245572c45c969429":
		return await _finish_result({"error":"canonical sporting trace mismatch"})
	host.race.running=false
	var frozen_hash: String=Codec.sporting_hash(host.race,session.policy)
	var frozen_hashes: String=Codec.digest(session.hashes)
	var trace_hash: String=Codec.digest(trace)
	var trace_bytes: int=var_to_bytes(trace).size()
	var before_models: int=host.world_view.live_cars.size()
	var update_us: Array=[]
	var draw_rows: Array=[]
	var inspection: Dictionary={}
	mark_phase("playback")
	var tree_start: int=Time.get_ticks_usec()
	var last_draw: int=tree_start
	# This camera/HUD is not following the live simulation; only the world
	# receives the detached snapshots, one per frame, with fixed motion delta.
	for i in range(limit):
		if render: await tree.process_frame
		if host.is_processing() or host.race.running or host.replay_session!=session or session.tick!=limit or session.cursor!=2:
			return await _finish_result({"error":"simulation advanced during renderer playback"})
		var start: int=Time.get_ticks_usec()
		host.world_view.set_race_cars(trace[i],host.focused_id,DRAW_DELTA)
		update_us.append(Time.get_ticks_usec()-start)
		if i==0: mark_phase("first_update_done")
		if host.world_view.live_cars.size()!=24:
			return await _finish_result({"error":"renderer car coverage"})
		for car in trace[i]:
			if not host.world_view.live_cars.has(int(car.id)):
				return await _finish_result({"error":"renderer identity coverage"})
		if render:
			await RenderingServer.frame_post_draw
			var now: int=Time.get_ticks_usec()
			var draws: int=host.world_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			if now<=last_draw or draws<=0 or tree.root.size!=Vector2i(1920,1080) or not host.world_container.is_visible_in_tree():
				return await _finish_result({"error":"renderer draw or viewport coverage"})
			draw_rows.append([i+1,now-last_draw,draws])
			last_draw=now
		if i+1==inspection_target:
			# Hold the same submitted car state. This is a subsequent-frame
			# inspection, NOT a capture of the original initialization stall.
			var pose_before: String=Codec.digest(host.world_view.occupation)
			inspection={"snapshot":i+1,"pose_sha256":pose_before,"trace_sha256":trace_hash,
				"draw_calls_before_hold":draw_rows[-1][2],"hold_seconds":INSPECTION_SECONDS}
			var hold_start: int=Time.get_ticks_usec()
			var until: int=hold_start+int(INSPECTION_SECONDS*1000000)
			var held_draws: int=0
			var state: Dictionary=inspection_state(tree,session)
			var failures: Array=inspection_violations(state,limit)
			if not failures.is_empty():
				return await _finish_result(inspection_failure(state,failures,i+1,0,held_draws))
			inspection["state_before_hold"]=state
			print("RENDERDOC_047_HOLD ",JSON.stringify(inspection)," — F12 once while held")
			while Time.get_ticks_usec()<until:
				await tree.process_frame
				state=inspection_state(tree,session)
				failures=inspection_violations(state,limit)
				if not failures.is_empty():
					return await _finish_result(inspection_failure(state,failures,i+1,Time.get_ticks_usec()-hold_start,held_draws))
				await RenderingServer.frame_post_draw
				state=inspection_state(tree,session)
				failures=inspection_violations(state,limit)
				var held_calls: int=host.world_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
				if held_calls<=0: failures.append("held_draw_calls")
				if not failures.is_empty():
					return await _finish_result(inspection_failure(state,failures,i+1,Time.get_ticks_usec()-hold_start,held_draws))
				held_draws+=1
			if Codec.digest(host.world_view.occupation)!=pose_before:
				return await _finish_result(inspection_failure(state,["occupation_digest"],i+1,Time.get_ticks_usec()-hold_start,held_draws))
			inspection["state_after_hold"]=state
			inspection["held_draws"]=held_draws
			inspection["hold_elapsed_us"]=Time.get_ticks_usec()-hold_start
			print("RENDERDOC_047_HOLD_DONE ",JSON.stringify(inspection))
		if i==0: mark_phase("first_iteration_done")
		if i==26: mark_phase("iteration27_done")
		if Time.get_ticks_usec()-tree_start>MAX_WALL_USEC:
			return await _finish_result({"error":"renderer deadline"})
	var render_elapsed: int=Time.get_ticks_usec()-tree_start
	mark_phase("playback_done")
	if Codec.sporting_hash(host.race,session.policy)!=frozen_hash or Codec.digest(session.hashes)!=frozen_hashes or Codec.digest(trace)!=trace_hash:
		return await _finish_result({"error":"renderer mutated sporting or trace data"})
	var report: Dictionary={"schema":2,"phase_markers":phase_markers,"inspection":inspection,"fixture":"fixed_tick_renderer_047","mode":"renderdoc_inspection" if inspection_target!=0 else ("physical" if render else "headless_smoke"),
		"ticks":limit,"cars":24,"track":"ITA","seed":660,"initial_hash":prepared.initial_hash,"command_hash":prepared.command_hash,
		"official_prefix_checked":144,"sporting_hashes":Array(session.hashes),"trace_sha256":trace_hash,
		"trace_bytes":trace_bytes,"simulation_tick_us":tick_us,"capture_us":capture_us,"capture_elapsed_us":capture_elapsed,
		"renderer_update_us":update_us,"draw_rows":draw_rows,"renderer_elapsed_us":render_elapsed,
		"models_before_playback":before_models,"models_after_playback":host.world_view.live_cars.size(),
		"frozen_sporting_hash":frozen_hash,"frozen_tick":session.tick,"commands_consumed":session.cursor,
		"pose_digest":Codec.digest(host.world_view.occupation),"world_viewport":[host.world_viewport.size.x,host.world_viewport.size.y],
		"adapter":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"godot":version.string,
		"limitations":["Fixed one snapshot per draw, not the live 32x scheduler or camera path.",
		"Capture precedes playback in the same process; not a cold start or separate process benchmark.",
		"Headless update timings are not GPU performance. Physical draw intervals are not GPU durations."]}
	return await _finish_result(report)
