extends "res://scripts/car_model_3d.gd"
## Opt-in QA adapter for the exact GT RC3 scenes. The public track API stays intact.

const ASSET_DIR := "res://assets/next_gen_preview/rc3/"
const THRESHOLDS := [18.0, 30.0, 45.0]
const HYSTERESIS := 2.0
const GT_RADIUS := 0.33015
const CORNERS := ["L_F", "R_F", "L_R", "R_R"]
const SPIN_PARTS := ["Wheel", "Rim", "Hub", "Spokes", "CenterNut", "BrakeDisc"]
const SERVICE_PARTS := ["Wheel", "Rim", "Spokes", "CenterNut"]
const STEER_PARTS := SPIN_PARTS + ["Caliper"]

var levels: Array[Node3D] = []
var mechanical: Array[Dictionary] = []
var rubber: Array[StandardMaterial3D] = []
var level := 0
var spin_angle := 0.0
var suspension_travel := 0.0
var moving_parts: Array
var wheel_radius: float


static func load_scenes() -> Array[PackedScene]:
	return load_staged_scenes(ASSET_DIR, "apex-gt")


static func load_staged_scenes(directory: String, stem: String) -> Array[PackedScene]:
	var result: Array[PackedScene] = []
	for index in 4:
		var path := directory + "%s-lod%d.glb" % [stem, index]
		if not ResourceLoader.exists(path):
			push_warning("Preview assets unavailable: " + path + ". Stage the local asset and import the project.")
			return []
		var scene := load(path) as PackedScene
		if scene == null:
			push_warning("Preview scene could not be loaded: " + path)
			return []
		result.append(scene)
	return result


func _init(color_code: String, team: String, number: int, scenes: Array[PackedScene], ember: Texture2D) -> void:
	super(color_code, team, number)
	moving_parts = _moving_parts()
	wheel_radius = _wheel_radius()
	for scene in scenes:
		var variant := scene.instantiate() as Node3D
		add_child(variant)
		variant.visible = levels.is_empty()
		levels.append(variant)
		_apply_paint(variant, ember if number % 2 == 0 else null)
		var parts := {}
		for corner in CORNERS:
			for prefix in moving_parts:
				var key: String = prefix + "_" + corner
				var part := variant.get_node(NodePath(key)) as Node3D
				parts[key] = [part, part.transform]
			var wheel := variant.get_node("Wheel_" + corner) as MeshInstance3D
			var material := wheel.get_active_material(0).duplicate() as StandardMaterial3D
			wheel.set_surface_override_material(0, material)
			rubber.append(material)
		mechanical.append(parts)
	_bind_active_wheels()


func _moving_parts() -> Array:
	return STEER_PARTS


func _wheel_radius() -> float:
	return GT_RADIUS


func _build_model(number: int) -> void:
	_add_markers(number)


func _apply_paint(variant: Node3D, alternate: Texture2D) -> void:
	var body := variant.get_node("BodyShell") as MeshInstance3D
	var paint := body.get_active_material(0).duplicate() as StandardMaterial3D
	if alternate != null:
		paint.albedo_texture = alternate
	paint.albedo_color = Color.WHITE.lerp(team_color, 0.24)
	body.set_surface_override_material(0, paint)
	if alternate == null:
		return
	for part: MeshInstance3D in variant.find_children("*", "MeshInstance3D", true, false):
		if part.name != "Canopy" and not part.name.begins_with("Mirror_"):
			continue
		for surface in part.mesh.get_surface_count():
			var original := part.get_active_material(surface) as StandardMaterial3D
			if original.resource_name == "Roof":
				var roof := original.duplicate() as StandardMaterial3D
				roof.albedo_color = Color("#9b422b")
				part.set_surface_override_material(surface, roof)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		update_lod(camera.global_position.distance_to(global_position))


func update_lod(distance: float) -> void:
	var next := level
	while next < THRESHOLDS.size() and distance >= THRESHOLDS[next] + HYSTERESIS:
		next += 1
	while next > 0 and distance <= THRESHOLDS[next - 1] - HYSTERESIS:
		next -= 1
	if next == level:
		return
	levels[level].hide()
	level = next
	_bind_active_wheels()
	_apply_mechanics()
	levels[level].show()


func update_motion(traveled_distance: float, steering: float, delta: float) -> void:
	if delta <= 0.0:
		return
	var rate := 1.0 - exp(-8.0 * delta)
	steer_value = lerpf(steer_value, clampf(steering, -0.27, 0.27), rate)
	var distance := maxf(0.0, traveled_distance) / scale.x
	spin_angle = fposmod(spin_angle - distance / wheel_radius, TAU)
	driven_meters += distance
	var travel := 0.009 * sin(driven_meters * 3.5) * clampf(distance / delta / 6.0, 0, 1)
	suspension_travel = lerpf(suspension_travel, travel, rate)
	_apply_mechanics()


func _bind_active_wheels() -> void:
	wheel_spins.clear()
	for corner in CORNERS:
		wheel_spins.append(mechanical[level]["Wheel_" + corner][0] as Node3D)


func _apply_mechanics() -> void:
	var parts := mechanical[level]
	for corner in CORNERS:
		var steer := Basis(Vector3.UP, steer_value if corner.ends_with("_F") else 0.0)
		for prefix in moving_parts:
			var key: String = prefix + "_" + corner
			var part := parts[key][0] as Node3D
			var rest: Transform3D = parts[key][1]
			var pose := steer * rest.basis
			if prefix in SPIN_PARTS:
				pose *= Basis(Vector3.UP, spin_angle)
			part.transform = Transform3D(pose, rest.origin + Vector3.UP * suspension_travel)
			if prefix in SERVICE_PARTS:
				part.visible = pit_wheels_visible


func set_race_animation(_drs_open: bool, _delta: float) -> void:
	# The GT has a fixed rear wing. The Formula-style sporting model remains authoritative.
	pass


func set_tire_compound(compound: String) -> void:
	if tire_display_name == compound:
		return
	tire_display_name = compound
	var accent: Color = {
		"Macio": Color("#ffdb48"), "Duro": Color("#d1d6d9"),
		"Intermediário": Color("#48cf74"), "Chuva": Color("#4c8eff"),
	}.get(compound, Color("#f0eee2"))
	for material in rubber:
		material.albedo_color = Color("#17191b").lerp(accent, 0.12)


func set_pit_wheel_swap(phase: float, begin_phase: float, end_phase: float) -> void:
	var fraction := (phase - begin_phase) / maxf(0.001, end_phase - begin_phase)
	var show := fraction <= 0.32 or fraction >= 0.55
	if show != pit_wheels_visible:
		pit_wheels_visible = show
		_apply_mechanics()
