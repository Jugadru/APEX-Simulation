extends "res://scripts/car_model_3d.gd"
## Race adapter for the installed REBORNS. The GLBs retain their authored materials.

const StagedScenes = preload("res://scripts/presentation/gt_rc3_preview.gd")
const PROFILES := ["reborn-2012", "reborn-endurance", "reborn-gt"]
const CORNERS := ["LF", "RF", "LR", "RR"]
const MONO_CORNERS := ["DE", "DD", "TE", "TD"]
const THRESHOLDS := [18.0, 30.0, 45.0]
const HYSTERESIS := 2.0
const DRS_OPEN_ANGLE := 0.32
const DRS_COUPLER := "DRS_Coupler"
const COMPOUND_COLORS := {
	"Macio": Color("#ffdb48"), "Duro": Color("#d1d6d9"),
	"Intermediário": Color("#48cf74"), "Chuva": Color("#4c8eff"),
}

var levels: Array[Node3D] = []
var mechanisms: Array[Array] = []
var flaps: Array[Node3D] = []
var drs_actuators: Array[Dictionary] = []
var rubber: Dictionary = {}
var active_level := 0
var distance_turned := 0.0
var suspension_travel := 0.0


static func load_scenes(profile: String) -> Array[PackedScene]:
	var directory := "res://assets/next_gen_preview/%s/" % profile
	var staged := StagedScenes.load_staged_scenes(directory, "apex-reborn")
	var result: Array[PackedScene] = []
	for index in staged.size():
		var model := staged[index].instantiate() as Node3D
		if model == null:
			return []
		var variant := _prepare(model, profile)
		if variant == null:
			model.free()
			push_warning("Vehicle %s: missing required wheel, brake, or DRS parts in LOD%d." % [profile, index])
			return []
		for node in variant.find_children("*", "Node", true, false):
			node.owner = variant
		var scene := PackedScene.new()
		var error := scene.pack(variant)
		variant.free()
		if error != OK:
			push_warning("Preview %s: could not pack LOD%d." % [profile, index])
			return []
		result.append(scene)
	return result


static func _prepare(model: Node3D, profile: String) -> Node3D:
	var variant := Node3D.new()
	var wheels: Array[Dictionary] = []
	for index in CORNERS.size():
		var corner: String = CORNERS[index]
		var wheel: Node3D
		var tire: Node3D
		var disc: Node3D
		var caliper: Node3D
		match profile:
			"reborn-2012":
				var label: String = MONO_CORNERS[index]
				wheel = _part(model, "Roda " + label)
				tire = wheel
				disc = _part(model, "Freio " + label)
			"reborn-endurance":
				wheel = _part(model, "Tyre " + corner)
				tire = wheel
				disc = _part(model, "Disk " + corner)
				caliper = _part(model, "Brake " + corner)
			"reborn-gt":
				wheel = _part(model, "WHEEL_" + corner + "_*")
				tire = _part(model, "GEO_TIRE_" + corner + "_*")
				disc = _part(model, "DISC_" + corner + "_*")
				caliper = _part(model, "SUSP_" + corner + "_*")
		var bounds := _bounds(tire)
		if wheel == null or disc == null or not bounds.has_volume() or (profile != "reborn-2012" and caliper == null):
			variant.free()
			return null
		wheels.append({"wheel": wheel, "disc": disc, "caliper": caliper, "bounds": bounds})
	var flap := _part(model, "DRS_Flap")
	if profile == "reborn-2012" and (flap == null or _drs_rig(model) == null):
		variant.free()
		return null
	# Serialize the transformed hierarchy, without linking a fresh instance of
	# the imported scene whose original stationary wheels would be restored.
	model.scene_file_path = ""
	model.name = "Artwork"
	variant.add_child(model)
	if flap:
		var hinge := Node3D.new()
		hinge.name = "DRS_Flap"
		hinge.position = _relative_transform(flap, variant).origin
		variant.add_child(hinge)
		_move(flap, hinge, variant)
	for index in CORNERS.size():
		var wheel: Dictionary = wheels[index]
		var bounds: AABB = wheel["bounds"]
		var hub := Node3D.new()
		hub.name = CORNERS[index]
		hub.position = bounds.get_center()
		hub.set_meta("rest_height", hub.position.y)
		hub.set_meta("radius", bounds.size.y * 0.5)
		variant.add_child(hub)
		var spin := Node3D.new()
		spin.name = "Spin"
		hub.add_child(spin)
		var service_wheel: Node3D = wheel["wheel"]
		var disc: Node3D = wheel["disc"]
		_move(service_wheel, spin, variant)
		service_wheel.name = "Wheel"
		_move(disc, spin, variant)
		var caliper: Node3D = wheel["caliper"]
		if caliper:
			_move(caliper, hub, variant)
	return variant


static func _part(model: Node3D, pattern: String) -> Node3D:
	var matches := model.find_children(pattern, "Node3D", true, false)
	return matches[0] as Node3D if matches.size() == 1 else null


static func _drs_rig(model: Node3D) -> Skeleton3D:
	for rig: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		if rig.find_bone(DRS_COUPLER) >= 0:
			return rig
	return null


static func _bounds(node: Node3D) -> AABB:
	if node == null:
		return AABB()
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	var result := AABB()
	for part: MeshInstance3D in parts:
		var bounds := _relative_transform(part, null) * part.get_aabb()
		result = result.merge(bounds) if result.has_volume() else bounds
	return result


static func _relative_transform(part: Node3D, stop: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	while part != stop:
		result = part.transform * result
		part = part.get_parent() as Node3D
	return result


static func _move(part: Node3D, parent: Node3D, variant: Node3D) -> void:
	var transform_in_variant := _relative_transform(part, variant)
	for descendant in part.find_children("*", "Node", true, false):
		descendant.owner = null
	part.owner = null
	part.reparent(parent, false)
	part.transform = _relative_transform(parent, variant).affine_inverse() * transform_in_variant


func _init(color_code: String, team: String, number: int, scenes: Array[PackedScene]) -> void:
	super(color_code, team, number)
	for scene in scenes:
		var variant := scene.instantiate() as Node3D
		add_child(variant)
		variant.visible = levels.is_empty()
		levels.append(variant)
		flaps.append(variant.get_node_or_null("DRS_Flap") as Node3D)
		var actuator := {}
		var rig := _drs_rig(variant)
		if rig:
			var bone := rig.find_bone(DRS_COUPLER)
			var basis := _relative_transform(rig, variant).basis * rig.get_bone_global_rest(bone).basis
			actuator = {
				"rig": rig,
				"bone": bone,
				"rest": rig.get_bone_pose_rotation(bone),
				"axis": (basis.inverse() * Vector3.RIGHT).normalized(),
			}
		drs_actuators.append(actuator)
		var wheels: Array[Dictionary] = []
		for corner: String in CORNERS:
			var hub := variant.get_node(corner) as Node3D
			wheels.append({
				"hub": hub,
				"spin": hub.get_node("Spin") as Node3D,
				"wheel": hub.get_node("Spin/Wheel") as Node3D,
				"rest_height": float(hub.get_meta("rest_height")),
				"radius": float(hub.get_meta("radius")),
			})
		mechanisms.append(wheels)


func _build_model(number: int) -> void:
	_add_markers(number)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		update_lod(camera.global_position.distance_to(global_position))


func update_lod(distance: float) -> void:
	var next := active_level
	while next < THRESHOLDS.size() and distance >= THRESHOLDS[next] + HYSTERESIS:
		next += 1
	while next > 0 and distance <= THRESHOLDS[next - 1] - HYSTERESIS:
		next -= 1
	if next != active_level:
		levels[active_level].hide()
		active_level = next
		_apply_motion()
		_apply_wheel_visibility()
		_apply_drs()
		levels[active_level].show()


func update_motion(traveled_distance: float, steering: float, delta: float) -> void:
	if delta <= 0.0:
		return
	var rate := 1.0 - exp(-8.0 * delta)
	steer_value = lerpf(steer_value, clampf(steering, -0.27, 0.27), rate)
	var distance := maxf(0.0, traveled_distance) / scale.x
	distance_turned += distance
	var travel := 0.009 * sin(distance_turned * 3.5) * clampf(distance / delta / 6.0, 0.0, 1.0)
	suspension_travel = lerpf(suspension_travel, travel, rate)
	_apply_motion()


func _apply_motion() -> void:
	var wheels := mechanisms[active_level]
	for index in wheels.size():
		var mount: Dictionary = wheels[index]
		var hub: Node3D = mount["hub"]
		var spin: Node3D = mount["spin"]
		hub.position.y = float(mount["rest_height"]) + suspension_travel
		if index < 2:
			hub.rotation.y = steer_value
		spin.rotation.x = fposmod(-distance_turned / float(mount["radius"]), TAU)


func _apply_wheel_visibility() -> void:
	for mount: Dictionary in mechanisms[active_level]:
		(mount["wheel"] as Node3D).visible = pit_wheels_visible


func _apply_drs() -> void:
	var flap := flaps[active_level]
	if flap == null:
		return
	flap.rotation.x = drs_angle
	var actuator := drs_actuators[active_level]
	var rig: Skeleton3D = actuator["rig"]
	var rest: Quaternion = actuator["rest"]
	rig.set_bone_pose_rotation(actuator["bone"], rest * Quaternion(actuator["axis"], drs_angle))


func set_race_animation(drs_open: bool, delta: float) -> void:
	if flaps[active_level] == null:
		return
	drs_angle = lerpf(drs_angle, DRS_OPEN_ANGLE if drs_open else 0.0, 1.0 - exp(-9.0 * maxf(delta, 0.0)))
	_apply_drs()


func set_tire_compound(compound: String) -> void:
	if tire_display_name == compound:
		return
	tire_display_name = compound
	if rubber.is_empty():
		for variant in levels:
			for corner: String in CORNERS:
				var wheel := variant.get_node(corner + "/Spin/Wheel")
				var parts := wheel.find_children("*", "MeshInstance3D", true, false)
				if wheel is MeshInstance3D:
					parts.append(wheel)
				for part: MeshInstance3D in parts:
					for index in part.mesh.get_surface_count():
						var material := part.get_active_material(index) as StandardMaterial3D
						if material == null:
							continue
						var label := material.resource_name.to_lower()
						if not (label.contains("slick") or label.contains("tire") or label.contains("tyre")):
							continue
						var local := material.duplicate() as StandardMaterial3D
						part.set_surface_override_material(index, local)
						rubber[local] = material.albedo_color
	var accent: Color = COMPOUND_COLORS.get(compound, Color("#f0eee2"))
	for material: StandardMaterial3D in rubber:
		var original: Color = rubber[material]
		material.albedo_color = original.lerp(original * accent, 0.25)


func set_pit_wheel_swap(phase: float, begin_phase: float, end_phase: float) -> void:
	var fraction := (phase - begin_phase) / maxf(0.001, end_phase - begin_phase)
	var show_wheels := fraction <= 0.32 or fraction >= 0.55
	if show_wheels != pit_wheels_visible:
		pit_wheels_visible = show_wheels
		_apply_wheel_visibility()
