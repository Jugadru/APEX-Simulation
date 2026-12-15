extends "res://scripts/car_model_3d.gd"
## Explicit QA preview only. Never selected by the official grid.
class_name ApexProduction03BPreview

const CORNERS := ["L_F", "R_F", "L_R", "R_R"]
const SPIN := ["Wheel", "Rim", "Hub", "Spokes", "CenterNut", "BrakeDisc"]
const SERVICE := ["Wheel", "Rim", "Spokes", "CenterNut"]
const THRESHOLDS := [25.0, 70.0]
const HYSTERESIS := 3.0

var variants: Array[Node3D] = []
var mechanics: Array[Dictionary] = []
var radii: Dictionary = {}
var angles: Dictionary = {}
var rubber: Array[StandardMaterial3D] = []
var level := 0
var travel := 0.0

static func create_review(color_code: String, team: String, number: int,
		scenes: Array[PackedScene], corners: Dictionary) -> ApexProduction03BPreview:
	if scenes.size() != 3 or corners.size() != 4:
		return null
	var copies: Array[Node3D] = []
	var poses: Dictionary = {}
	for scene in scenes:
		if scene == null:
			_free_copies(copies)
			return null
		var instance := scene.instantiate()
		var variant := instance as Node3D
		if variant == null:
			if instance != null:
				instance.free()
			_free_copies(copies)
			return null
		copies.append(variant)
		for corner in CORNERS:
			var row = corners.get(corner)
			if not row is Dictionary:
				_free_copies(copies)
				return null
			var radius = row.get("radius_m")
			var pivot = row.get("pivot_m")
			if not (radius is float or radius is int) or not is_finite(float(radius)) or float(radius) <= 0.0:
				_free_copies(copies)
				return null
			if not pivot is Array or pivot.size() != 3:
				_free_copies(copies)
				return null
			for coordinate in pivot:
				if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)):
					_free_copies(copies)
					return null
			var expected := Vector3(float(pivot[0]), float(pivot[1]), float(pivot[2]))
			for prefix in SPIN + ["Caliper"]:
				var key: String = prefix + "_" + corner
				var part := variant.get_node_or_null(NodePath(key)) as MeshInstance3D
				if part == null or part.mesh == null or part.mesh.get_surface_count() == 0:
					_free_copies(copies)
					return null
				var pose := part.transform
				if not pose.origin.is_equal_approx(expected) or not (pose.basis * Vector3.UP).is_equal_approx(Vector3.RIGHT):
					_free_copies(copies)
					return null
				if poses.has(key) and not pose.is_equal_approx(poses[key]):
					_free_copies(copies)
					return null
				poses[key] = pose
				if prefix == "Wheel" and not part.get_active_material(0) is StandardMaterial3D:
					_free_copies(copies)
					return null
	return ApexProduction03BPreview.new(color_code, team, number, copies, corners)

static func _free_copies(copies: Array[Node3D]) -> void:
	for item in copies:
		item.free()

func _init(color_code: String, team: String, number: int, copies: Array[Node3D],
		corners: Dictionary) -> void:
	super(color_code, team, number)
	for corner in CORNERS:
		radii[corner] = float(corners[corner]["radius_m"])
		angles[corner] = 0.0
	for variant in copies:
		add_child(variant)
		variant.visible = variants.is_empty()
		variants.append(variant)
		var parts := {}
		for corner in CORNERS:
			for prefix in SPIN + ["Caliper"]:
				var key: String = prefix + "_" + corner
				var part := variant.get_node(NodePath(key)) as MeshInstance3D
				parts[key] = [part, part.transform]
			var wheel := variant.get_node("Wheel_" + corner) as MeshInstance3D
			var mat := wheel.get_active_material(0).duplicate() as StandardMaterial3D
			wheel.set_surface_override_material(0, mat)
			rubber.append(mat)
		mechanics.append(parts)
	_bind_active_wheels()

func _build_model(number: int) -> void:
	_add_markers(number)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		update_lod(camera.global_position.distance_to(global_position))

func update_lod(distance: float) -> void:
	if not is_finite(distance) or distance < 0.0:
		return
	var next := level
	while next < 2 and distance >= THRESHOLDS[next] + HYSTERESIS:
		next += 1
	while next > 0 and distance <= THRESHOLDS[next - 1] - HYSTERESIS:
		next -= 1
	if next == level:
		return
	variants[level].hide()
	level = next
	_bind_active_wheels()
	_apply_mechanics()
	variants[level].show()

func _bind_active_wheels() -> void:
	wheel_spins.clear()
	for corner in CORNERS:
		wheel_spins.append(mechanics[level]["Wheel_" + corner][0] as Node3D)

func update_motion(traveled_distance: float, steering: float, delta: float) -> void:
	if not is_finite(traveled_distance) or not is_finite(steering) or not is_finite(delta) or delta <= 0.0 or scale.x <= 0.0:
		return
	var distance := maxf(0.0, traveled_distance) / scale.x
	var rate := 1.0 - exp(-8.0 * delta)
	steer_value = lerpf(steer_value, clampf(steering, -0.27, 0.27), rate)
	driven_meters += distance
	for corner in CORNERS:
		angles[corner] = fposmod(float(angles[corner]) - distance / float(radii[corner]), TAU)
	travel = lerpf(travel, 0.009 * sin(driven_meters * 3.5) * clampf(distance / delta / 6.0, 0.0, 1.0), rate)
	_apply_mechanics()

func _apply_mechanics() -> void:
	var parts := mechanics[level]
	for corner in CORNERS:
		var steer := Basis(Vector3.UP, steer_value if corner.ends_with("_F") else 0.0)
		for prefix in SPIN + ["Caliper"]:
			var key: String = prefix + "_" + corner
			var part := parts[key][0] as Node3D
			var rest: Transform3D = parts[key][1]
			var pose := steer * rest.basis
			if prefix in SPIN:
				pose *= Basis(Vector3.UP, float(angles[corner]))
			part.transform = Transform3D(pose, rest.origin + Vector3.UP * travel)
			if prefix in SERVICE:
				part.visible = pit_wheels_visible

func set_race_animation(_drs_open: bool, _delta: float) -> void:
	# No certified moving DRS hinge in this manifest. Never activate by default.
	pass

func set_tire_compound(compound: String) -> void:
	if tire_display_name == compound:
		return
	tire_display_name = compound
	var accent: Color = {"Macio": Color("#ffdb48"), "Duro": Color("#d1d6d9"),
		"Intermediário": Color("#48cf74"), "Chuva": Color("#4c8eff")}.get(compound, Color("#f0eee2"))
	for material in rubber:
		material.albedo_color = Color("#17191b").lerp(accent, 0.12)

func set_pit_wheel_swap(phase: float, begin_phase: float, end_phase: float) -> void:
	var target_visible := true
	if phase >= begin_phase and phase < end_phase:
		var fraction := clampf((phase - begin_phase) / maxf(0.001, end_phase - begin_phase), 0.0, 1.0)
		target_visible = not (fraction > 0.32 and fraction < 0.55)
	if target_visible != pit_wheels_visible:
		pit_wheels_visible = target_visible
		_apply_mechanics()
