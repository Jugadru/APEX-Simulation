extends SceneTree
const Preview = preload("res://scripts/presentation/production_03b_preview.gd")
var failures: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func make_scene(corners: Dictionary, missing: bool = false) -> PackedScene:
	var model := Node3D.new()
	for corner in Preview.CORNERS:
		var p: Array = corners[corner]["pivot_m"]
		for prefix in Preview.SPIN + ["Caliper"]:
			if missing and corner == "L_F" and prefix == "Caliper":
				continue
			var part := MeshInstance3D.new()
			part.name = prefix + "_" + corner
			var box := BoxMesh.new()
			box.material = StandardMaterial3D.new()
			part.mesh = box
			part.transform = Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(p[0], p[1], p[2]))
			model.add_child(part)
			part.owner = model
	var packed := PackedScene.new()
	check(packed.pack(model) == OK, "fixture pack")
	model.free()
	return packed

func run() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://qa/production_03b/review-lock.json"))
	if not data is Dictionary:
		quit(1)
		return
	var cars: Array[Node3D] = []
	for family in ["2012", "gt", "endurance"]:
		var corners: Dictionary = data["families"][family]["receipt"]["articulation_static"]["corners"]
		var scenes: Array[PackedScene] = [make_scene(corners), make_scene(corners), make_scene(corners)]
		var incomplete: Array[PackedScene] = [scenes[0], scenes[1]]
		check(Preview.create_review("#ffffff", "", 1, incomplete, corners) == null, "reject incomplete LODs")
		var broken: Array[PackedScene] = [scenes[0], make_scene(corners, true), scenes[2]]
		check(Preview.create_review("#ffffff", "", 1, broken, corners) == null, "reject missing caliper")
		for i in range(8):
			var car := Preview.create_review("#ffffff", "", cars.size() + 1, scenes, corners)
			if car == null:
				failures.append("valid fixture rejected " + family)
				continue
			root.add_child(car)
			cars.append(car)
			car.set_process(false)
			car.update_motion(1.0, 0.2, 0.1)
			for corner in Preview.CORNERS:
				var expected := fposmod(-1.0 / float(corners[corner]["radius_m"]), TAU)
				check(is_equal_approx(float(car.angles[corner]), expected), "per-corner spin")
			var distances := [0.0, 26.0, 29.0, 72.0, 74.0, 68.0, 66.0, 23.0, 21.0, 100.0, 0.0]
			var expected_levels := [0, 0, 1, 1, 2, 2, 1, 1, 0, 2, 0]
			car.set_pit_wheel_swap(0.4, 0.0, 1.0)
			for k in range(distances.size()):
				car.update_lod(distances[k])
				check(car.level == expected_levels[k], "hysteresis")
				for j in range(3):
					check(car.variants[j].visible == (j == car.level), "single visible root")
				for corner in Preview.CORNERS:
					var parts: Dictionary = car.mechanics[car.level]
					var caliper := parts["Caliper_" + corner][0] as Node3D
					var rest: Transform3D = parts["Caliper_" + corner][1]
					var steer := Basis(Vector3.UP, car.steer_value if corner.ends_with("_F") else 0.0)
					check(caliper.basis.is_equal_approx(steer * rest.basis), "caliper does not spin")
					var wheel := parts["Wheel_" + corner][0] as Node3D
					var wheel_rest: Transform3D = parts["Wheel_" + corner][1]
					check(wheel.basis.is_equal_approx(steer * wheel_rest.basis * Basis(Vector3.UP, float(car.angles[corner]))), "spin preserved")
					check(wheel.position.is_equal_approx(wheel_rest.origin + Vector3.UP * car.travel), "suspension")
					check(not wheel.visible and caliper.visible, "pit service")
			car.set_pit_wheel_swap(0.9, 0.0, 1.0)
			check(car.wheel_spins[0].visible, "service restored")
			car.set_tire_compound("Chuva")
			check(car.tire_display_name == "Chuva", "compound")
	check(cars.size() == 24, "24 independent fixtures")
	for car in cars:
		car.free()
	if not failures.is_empty():
		print(failures)
		quit(1)
		return
	print("APEX_PRODUCTION_03B_FIXTURE_PASS")
	quit(0)
