extends SceneTree
## Drives the real main scene and compares its sporting history with the normal vehicle path.

const GTPreview = preload("res://scripts/presentation/gt_rc3_preview.gd")
const C02Preview = preload("res://scripts/presentation/monoposto_2012_c02_preview.gd")
const M01Preview = preload("res://scripts/presentation/monoposto_moderno_m01_preview.gd")
const E04Preview = preload("res://scripts/presentation/endurance_e04_preview.gd")
const RebornPreview = preload("res://scripts/presentation/reborn_preview.gd")
const Replay = preload("res://scripts/core/race_replay_0660.gd")
const Codec = preload("res://scripts/core/race_state_codec_0660.gd")
const SEED := 660
const FRAMES := 540
const STEP := 1.0 / 30.0
var errors: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)


func _check_model(host: Node, model: Node3D) -> Dictionary:
	var preview := model as GTPreview
	var active := host.world_view.camera_3d as Camera3D
	var initial := active.global_transform
	var observations: Array[int] = []
	for distance in [0.0, 19.0, 20.0, 31.0, 32.0, 45.0, 47.0, 44.0, 43.0, 28.0, 16.0, 100.0, 0.0]:
		active.global_position = model.global_position + Vector3.UP * float(distance)
		preview._process(0.0)
		observations.append(preview.level)
		var visible := 0
		for variant in preview.levels:
			visible += int(variant.visible)
		_check(visible == 1, "Exactly one locally visible explicit LOD")
	active.global_transform = initial
	_check(observations == [0,0,1,1,2,2,3,3,2,1,0,3,0], "LOD hysteresis and teleport")
	var before := preview.wheel_spins[0].transform
	var front_basis := preview.wheel_spins[0].basis.y
	var rear_basis := preview.wheel_spins[2].basis.y
	preview.update_motion(.42, .23, .10)
	_check(preview.wheel_spins[0].transform != before, "Wheel spin and travel")
	_check(preview.wheel_spins[0].basis.y.distance_to(front_basis) > 0.001, "Front steers")
	_check(preview.wheel_spins[2].basis.y.distance_to(rear_basis) < 0.0001, "Rear axle stays straight")
	var pose := preview.wheel_spins[0].transform
	preview.update_lod(60.0)
	_check(preview.wheel_spins[0].transform.is_equal_approx(pose), "Wheel pose survives LOD swap")
	preview.set_tire_compound("Chuva")
	_check(preview.rubber[0].albedo_color == preview.rubber.back().albedo_color, "Tire update through all LODs")
	preview.set_pit_wheel_swap(.52, .40, .70)
	_check(not preview.wheel_spins[0].visible, "Wheels hidden during service window")
	preview.update_lod(0.0)
	_check(not preview.wheel_spins[0].visible, "Wheel service persists across LOD")
	preview.set_pit_wheel_swap(-1.0, .40, .70)
	_check(preview.wheel_spins[0].visible, "Wheels return after service")
	_check(preview.get_node_or_null("FocusDisc") != null and preview.get_node_or_null("NumberTag") != null,
		"Selection markers preserve the Track3D contract")
	return {"levels": observations, "meshes_by_lod": preview.levels.map(
		func(variant): return variant.find_children("*", "MeshInstance3D", true, false).size())}


func _check_imports(preview_scenes: Array[PackedScene], mode: String) -> Dictionary:
	var modern := mode == "m01"
	var endurance := mode == "e04"
	var directory := M01Preview.M01_DIR if modern else C02Preview.C02_DIR
	var asset := "monoposto-moderno" if modern else "monoposto-2012"
	if endurance:
		directory = E04Preview.E04_DIR
		asset = "endurance"
	elif mode == "rc3":
		directory = GTPreview.ASSET_DIR
		asset = "gt"
	var contract: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		directory + "legacy-%s-contract.json" % asset))
	var counts: Array[int] = []
	for scene in preview_scenes:
		var variant := scene.instantiate() as Node3D
		for part_name in contract.nodes:
			var part := variant.get_node_or_null(part_name) as Node3D
			_check(part != null, "Missing pivot " + part_name)
			if part == null:
				continue
			var node: Dictionary = contract.nodes[part_name]
			var t: Array = node.position
			var q: Array = node.rotation
			var rest := Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()),
				Vector3(t[0], t[1], t[2]))
			_check(part.transform.is_equal_approx(rest), "Historical transform " + part_name)
		if mode in ["m01", "c02"]:
			var flap := variant.get_node("DRS_Flap") as MeshInstance3D
			_check(flap != null and flap.position.distance_to((Vector3(0, 1.01, 2.235) if modern else Vector3(0, 1, 2.22))) < .00001, "DRS pivot")
		var triangles := 0
		for item: MeshInstance3D in variant.find_children("*", "MeshInstance3D", true, false):
			for index in item.mesh.get_surface_count():
				var raw := RenderingServer.mesh_get_surface(item.mesh.get_rid(), index)
				_check(raw.get("lods", []).is_empty(), "Import generated implicit LODs")
				var material := item.mesh.surface_get_material(index) as StandardMaterial3D
				_check(material.ao_enabled and material.ao_on_uv2 and material.ao_texture != null, "Baked AO on UV2")
				triangles += int(item.mesh.surface_get_array_index_len(index) / 3.0)
		counts.append(triangles)
		variant.free()
	var expected := [15912,12112,8364,5320] if modern else [15724,11812,7320,4340]
	if endurance:
		expected = [13160,9440,5900,3448]
	elif mode == "rc3":
		expected = [14496,10088,5936,3320]
	_check(counts == expected, "Exact triangle distribution")
	return {"historical_pivots_per_lod": contract.nodes.size(), "triangles": counts}


func _check_reborn(model: Node3D, mode: String) -> Dictionary:
	var preview := model as RebornPreview
	preview.update_lod(0.0)
	var near := preview.levels[0]
	var hubs: Array[Node3D] = []
	var initial_heights: Array[float] = []
	for corner: String in RebornPreview.CORNERS:
		var hub := near.get_node(corner) as Node3D
		hubs.append(hub)
		initial_heights.append(hub.position.y)
		_check(absf(hub.position.x) > 0.6 and absf(hub.position.z) > 1.0, "Centered wheel pivot " + corner)
	for direction: float in [-0.23, 0.23]:
		preview.update_motion(0.42, direction, 0.5)
		for i in hubs.size():
			var spin := hubs[i].get_node("Spin") as Node3D
			var steered := hubs[i].rotation.y * direction > 0.0
			_check(steered if i < 2 else is_zero_approx(hubs[i].rotation.y), "Steering " + String(hubs[i].name))
			_check(not is_zero_approx(spin.rotation.x), "Spin " + String(hubs[i].name))
			_check(absf(hubs[i].position.y - initial_heights[i]) < 0.019, "Wheel travel envelope " + String(hubs[i].name))
	var flap := near.get_node_or_null("DRS_Flap") as Node3D
	_check((flap != null) == (mode == "reborn-2012"), "DRS appears on the monoposto")
	if flap:
		var previous := 0.0
		for _sample in 12:
			preview.set_race_animation(true, 0.04)
			_check(flap.rotation.x > previous, "DRS opens continuously")
			_check_drs_actuator(preview, near, flap)
			previous = flap.rotation.x
	preview.set_race_animation(true, 1.0)
	if flap:
		_check(absf(flap.rotation.x) > 0.3, "DRS reaches open position")
	preview.set_tire_compound("Chuva")
	_check(not preview.rubber.is_empty(), "Tire material responds to compound")
	preview.set_pit_wheel_swap(0.4, 0.0, 1.0)
	for hub in hubs:
		var spin := hub.get_node("Spin") as Node3D
		_check(not spin.get_node("Wheel").visible and spin.visible, "Pit removes just the service wheel")
	var selected_levels: Array[int] = []
	for distance in [0.0, 20.0, 32.0, 47.0, 44.0, 43.0, 28.0, 16.0]:
		preview.update_lod(distance)
		selected_levels.append(preview.active_level)
		var shown: Array[Node3D] = preview.levels.filter(func(level): return level.visible)
		_check(shown.size() == 1, "Only one REBORN LOD is visible")
		if shown.size() != 1:
			continue
		for i in RebornPreview.CORNERS.size():
			var hub := shown[0].get_node(RebornPreview.CORNERS[i]) as Node3D
			_check(hub.position.distance_to(hubs[i].position) < 0.05, "Wheel position survives LOD switch")
			_check(not hub.get_node("Spin/Wheel").visible, "Pit wheel stays hidden across LOD")
		var moved_flap := shown[0].get_node_or_null("DRS_Flap") as Node3D
		if moved_flap:
			_check(absf(moved_flap.rotation.x) > 0.3, "DRS pose survives LOD switch")
			_check_drs_actuator(preview, shown[0], moved_flap)
	_check(selected_levels == [0, 1, 2, 3, 3, 2, 1, 0], "REBORN LOD hysteresis")
	preview.set_pit_wheel_swap(0.6, 0.0, 1.0)
	if flap:
		var previous := flap.rotation.x
		for _sample in 12:
			preview.set_race_animation(false, 0.04)
			_check(flap.rotation.x < previous, "DRS closes continuously")
			_check_drs_actuator(preview, near, flap)
			previous = flap.rotation.x
	preview.set_race_animation(false, 1.0)
	_check(flap == null or absf(flap.rotation.x) < 0.001, "DRS returns to closed position")
	if flap:
		_check_drs_actuator(preview, near, flap)
	return {"levels": selected_levels, "tire_materials": preview.rubber.size()}


func _check_drs_actuator(preview: RebornPreview, variant: Node3D, flap: Node3D) -> void:
	var linkage := flap.find_child("DRS_Linkage", true, false) as MeshInstance3D
	var cylinder := variant.find_child("DRS_Actuator", true, false) as MeshInstance3D
	_check(linkage != null and cylinder != null and cylinder.skin != null, "DRS linkage and weighted actuator survive import")
	var actuator := preview.drs_actuators[preview.active_level]
	var rig: Skeleton3D = actuator["rig"]
	var id: int = actuator["bone"]
	var local_delta: Quaternion = (actuator["rest"] as Quaternion).inverse() * rig.get_bone_pose_rotation(id)
	var expected := Quaternion(actuator["axis"], flap.rotation.x)
	_check(local_delta.angle_to(expected) < 0.001, "Actuator follows flap angle")
	var fixed := rig.find_bone("DRS_Fixed")
	rig.force_update_all_bone_transforms()
	_check(fixed >= 0 and rig.get_bone_global_pose(fixed).is_equal_approx(rig.get_bone_global_rest(fixed)), "Actuator mounting pads stay fixed")
	var hinge := RebornPreview._relative_transform(rig, variant) * rig.get_bone_global_pose(id).origin
	_check(hinge.distance_to(flap.position) < 0.0002, "Actuator link shares the flap hinge")


func _check_c02_visual_state(host: Node, preview: Node3D) -> Dictionary:
	# Present a copied snapshot through the same Track3D entry point the game uses.
	var draw: Array = host.presentation.build(host.race.cars, host.selected_team,
		host.map_view, 0.0, false, -1.0).duplicate(true)
	var track := host.world_view as Node3D
	var focus: int = host.focused_id
	var driver: Dictionary
	for car in draw:
		if car.get("id") == focus:
			driver = car
			break
	if driver.is_empty():
		_check(false, "Focused driver missing from visual snapshot")
		return {}
	driver["pit_left"] = 0.0
	driver["drs_active"] = true
	preview.update_lod(0.0)
	track.set_race_cars(draw, focus, 1.0)
	var angle: float = preview.drs_hinges[0].rotation.x
	_check(absf(angle - C02Preview.DRS_OPEN) < .001, "Track3D activates DRS")
	var upright_pose: Transform3D = preview.mechanical[0]["Upright_L_F"][0].transform
	var hinge_angles: Array[float] = []
	for distance in [0.0,21.0,33.0,60.0]:
		preview.update_lod(distance)
		var hinge := preview.drs_hinges[preview.level] as Node3D
		hinge_angles.append(hinge.rotation.x)
		_check(absf(hinge.rotation.x-angle) < .00001, "DRS persists across LOD")
		_check(preview.mechanical[preview.level]["Upright_L_F"][0].transform.is_equal_approx(upright_pose),
			"Upright pose persists across LOD")
	driver["pit_left"] = 1.0
	driver["pit_phase"] = .52
	driver["pit_stage"] = "service"
	track.set_race_cars(draw, focus, 1.0)
	var pit_angle: float = preview.drs_hinges[preview.level].rotation.x
	_check(absf(pit_angle) < .001, "Track3D closes the flap in pit even while DRS is set in visual state")
	var alternate := track.preview_ember as Texture2D
	var alternate_count := 0
	var cars: Dictionary = track.live_cars
	for id in cars:
		if int(id) % 2 == 0:
			continue
		alternate_count += 1
		for variant in cars[id].levels:
			for name in C02Preview.PAINT_TARGETS:
				var part := variant.get_node(name) as MeshInstance3D
				_check(part.get_active_material(0).albedo_texture == alternate, "C02 alternate livery across LOD")
	_check(alternate_count == 12, "Alternate livery on half the QA grid")
	return {"open_angles_rad": hinge_angles, "pit_angle_rad": pit_angle, "alternate_cars": alternate_count}


func _capture_m01_material_review(host: Node, model: Node3D, output: String, stem: String) -> void:
	var shader := preload("res://qa/monoposto_moderno_m01/pbr_review.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	for channel in ["albedo", "normal", "orm", "emissive"]:
		var path := M01Preview.M01_DIR + "pbr/apex-m01-lod0-%s.png" % channel
		if not ResourceLoader.exists(path):
			_check(false, "Missing staged PBR review texture " + channel)
			return
		material.set_shader_parameter("baked_" + channel, load(path))
	var camera := host.world_view.camera_3d as Camera3D
	var basis := model.global_transform.basis.orthonormalized()
	model.update_lod(0.0)
	var variant: Node3D = model.levels[0]
	var parts := variant.find_children("*", "MeshInstance3D", true, false)
	var prior: Array[Material] = []
	for part: MeshInstance3D in parts:
		prior.append(part.material_override)
	for baked in [false, true]:
		if baked:
			for part: MeshInstance3D in parts:
				part.material_override = material
		for view: String in ["front", "rear"]:
			var offset := Vector3(2.9, 1.8, -4.2) if view == "front" else Vector3(-3.2, 2.0, 4.4)
			camera.global_position = model.global_position + basis * offset
			camera.look_at(model.global_position + Vector3.UP * .45)
			for frame in 12:
				await RenderingServer.frame_post_draw
			var image: Image = host.world_viewport.get_texture().get_image()
			var variant_name := "baked" if baked else "original"
			var filename := "%s-%s-%s.png" % [stem, variant_name, view]
			_check(image.save_png(output.path_join("captures/" + filename)) == OK, "M01 material review capture")
	for index in parts.size():
		parts[index].material_override = prior[index]


func _capture(host: Node, output: String, mode: String) -> Dictionary:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var camera := host.world_view.camera_3d as Camera3D
	var driver_id: int = host.focused_id
	if "--fixed-vehicle-camera" in OS.get_cmdline_user_args():
		driver_id = int(host.world_view.live_cars.keys().min())
	var model := host.world_view.live_cars[driver_id] as Node3D
	var basis := model.global_transform.basis.orthonormalized()
	camera.global_position = model.global_position + basis * Vector3(6.0, 3.6, -8.8)
	camera.look_at(model.global_position + Vector3.UP * .52)
	if model is GTPreview or model is RebornPreview:
		model.update_lod(camera.global_position.distance_to(model.global_position))
	await process_frame
	await RenderingServer.frame_post_draw
	var viewport: SubViewport = host.world_viewport
	var draw_calls := viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var image := root.get_texture().get_image()
	var stem := RenderingServer.get_current_rendering_method() + "-" + mode
	_check(image.save_png(output.path_join("captures/" + stem + ".png")) == OK, "Root screenshot")
	_check(host.world_viewport.get_texture().get_image().save_png(
		output.path_join("captures/" + stem + "-track.png")) == OK, "Track viewport screenshot")
	var timings: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in 160:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i >= 40:
			timings.append((now-last)/1000.0)
		last = now
	if mode == "m01" and "--pbr-review" in OS.get_cmdline_user_args():
		await _capture_m01_material_review(host, model, output, stem)
	var sorted := timings.duplicate()
	sorted.sort()
	return {"resolution": [image.get_width(),image.get_height()], "frames": timings,
		"p50_ms": (sorted[59]+sorted[60])/2.0, "p95_ms": sorted[113],
		"track_draw_calls": draw_calls,
		"adapter": RenderingServer.get_video_adapter_name(), "vsync": DisplayServer.window_get_vsync_mode(),
		"renderer": RenderingServer.get_current_rendering_method()}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		quit(2)
		return
	var out := args[0]
	var code := args[1]
	var mode := args[2]
	var is_reborn := mode in RebornPreview.PROFILES
	var use_preview := mode in ["rc3", "c02", "m01", "e04"] or is_reborn
	var capture := "--capture" in args
	var host := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(host)
	host.set_process(false)
	await process_frame
	var track_index := -1
	for i in host.season_tracks.size():
		if host.season_tracks[i].get("code") == code:
			track_index = i
			break
	if track_index < 0:
		push_error("Missing historic circuit " + code)
		quit(2)
		return
	host.selected_track_index = track_index
	host.seed_picker.value = SEED
	host.replay_recording_enabled = true
	host._start_race()
	host._change_visual_setting(2)
	host.race_hud_0620._change_hud_mode(1)
	host.race.running = true
	for i in FRAMES:
		host._process(STEP)
		if capture and i % 40 == 0:
			await process_frame
	var replay = host.replay_session
	var hashes: Array = Array(replay.hashes)
	var snapshot: String = Codec.sporting_hash(host.race, replay.policy)
	var archive: Dictionary = replay.export_data()
	var playback = Replay.new()
	_check(playback.load_data(archive), "Load recorded replay")
	_check(playback.seek(replay.tick / 2), "Seek to middle")
	_check(playback.seek(replay.tick), "Seek to live tick")
	_check(playback.first_divergence == -1 and Codec.sporting_hash(playback.race, playback.policy) == snapshot,
		"Replay sporting hash")
	_check(host.render_mode == 1 and host.world_viewport.own_world_3d, "Real game 3D mode")
	var cars: Dictionary = host.world_view.live_cars
	_check(cars.size() == 24 and hashes.size() > 70, "24 cars and at least 71 real ticks")
	var preview_count := 0
	for car in cars.values():
		preview_count += int(car is RebornPreview if is_reborn else car is GTPreview)
		if car is GTPreview:
			_check((car is C02Preview) == (mode in ["c02", "m01"]) and
				(car is M01Preview) == (mode == "m01") and (car is E04Preview) == (mode == "e04"), "Expected exact preview type")
	_check(preview_count == (24 if use_preview else 0), "Expected preview or original live models")
	var details := {}
	var model := cars.get(host.focused_id) as Node3D
	var original_state: String = Codec.sporting_hash(host.race, replay.policy)
	var evidence := {}
	if capture and model:
		evidence = await _capture(host, out, mode)
	if model is GTPreview:
		details = _check_model(host, model)
	if model is GTPreview:
		details["asset_contract"] = _check_imports(host.world_view.preview_scenes, mode)
	if model is C02Preview:
		details["drs_and_upright"] = _check_c02_visual_state(host, model)
	if model is RebornPreview:
		details = _check_reborn(model, mode)
	_check(original_state == snapshot and Codec.sporting_hash(host.race, replay.policy) == snapshot,
		"Visual operations preserve sporting state")
	var filename := "%s-%s%s.json" % [code, mode, "-" + evidence.get("renderer", "") if capture else ""]
	var file := FileAccess.open(out.path_join("reports/" + filename), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "PASS" if errors.is_empty() else "FAIL",
		"seed": SEED, "circuit": code, "cars": cars.size(), "preview_cars": preview_count,
		"ticks": replay.tick, "hashes": hashes, "sporting_hash": snapshot, "lod_proof": details,
		"capture": evidence, "issues": errors}, "  ") + "\n")
	file.close()
	for error in errors:
		push_error(error)
	host.free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
