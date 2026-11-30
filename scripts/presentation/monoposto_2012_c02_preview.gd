extends "res://scripts/presentation/gt_rc3_preview.gd"
## Visual adapter for the exact Monoposto 2012 C02 staging payload.

const C02_DIR := "res://qa/monoposto_2012_c02/local_assets/"
const C02_RADIUS := 0.3135
const DRS_OPEN := -0.32
const PAINT_TARGETS := ["Chassis", "Sidepod_L", "Sidepod_R"]
var drs_hinges: Array[Node3D] = []


func _init(color_code: String, team: String, number: int, scenes: Array[PackedScene], ember: Texture2D) -> void:
	super(color_code, team, number, scenes, ember)
	for variant in levels:
		drs_hinges.append(variant.get_node("DRS_Flap") as Node3D)


func _moving_parts() -> Array:
	return STEER_PARTS + ["Upright"]


func _wheel_radius() -> float:
	return C02_RADIUS


func _apply_paint(variant: Node3D, alternate: Texture2D) -> void:
	if alternate == null:
		return
	for target in PAINT_TARGETS:
		var part := variant.get_node(target) as MeshInstance3D
		for surface in part.mesh.get_surface_count():
			var original := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if original.resource_name == "Paint":
				var paint := original.duplicate() as StandardMaterial3D
				paint.albedo_texture = alternate
				part.set_surface_override_material(surface, paint)


func set_race_animation(drs_open: bool, delta: float) -> void:
	drs_angle = lerpf(drs_angle, DRS_OPEN if drs_open else 0.0, 1.0 - exp(-9.0 * maxf(delta, 0.0)))
	drs_hinges[level].rotation.x = drs_angle


func update_lod(distance: float) -> void:
	var previous := level
	super(distance)
	if previous != level:
		drs_hinges[level].rotation.x = drs_angle
