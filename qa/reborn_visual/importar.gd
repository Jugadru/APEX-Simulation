extends SceneTree
## Ensaio isolado dos GLBs locais. Não instancia a corrida nem grava recursos importados.

const MANIFEST := "res://qa/reborn_visual/candidatos.json"
const CORNERS := ["L_F", "R_F", "L_R", "R_R"]
const PARTS := ["Wheel", "Rim", "Hub", "Spokes", "CenterNut", "BrakeDisc", "Caliper"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not DirAccess.dir_exists_absolute(args[0]):
		push_error("Informe a pasta dos três projetos locais e o caminho de saída do relatório.")
		quit(2)
		return
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary or not manifest.get("modelos") is Array:
		push_error("Manifesto de candidatos inválido.")
		quit(2)
		return
	var results: Array[Dictionary] = []
	var passed := true
	for entry: Dictionary in manifest["modelos"]:
		var result := _probe(entry, args[0].path_join(entry["arquivo"]))
		passed = passed and bool(result["importacao_aprovada"])
		results.append(result)
	var report := {"godot": Engine.get_version_info()["string"], "importacao_aprovada": passed, "modelos": results}
	var destination := FileAccess.open(args[1], FileAccess.WRITE)
	if destination == null:
		push_error("Falha ao escrever o relatório: " + args[1])
		quit(2)
		return
	destination.store_string(JSON.stringify(report, "\t") + "\n")
	destination.close()
	print(JSON.stringify(report))
	quit(0 if passed else 1)


func _probe(entry: Dictionary, path: String) -> Dictionary:
	var result := {
		"id": entry["id"],
		"perfil_atual": entry["perfil_atual"],
		"sha256": FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "",
		"importacao_aprovada": false,
	}
	if result["sha256"] != entry["sha256"]:
		result["erro"] = "GLB ausente ou diferente da revisão registrada."
		return result
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(path, state)
	if error != OK:
		result["erro"] = "Falha ao importar GLB: " + error_string(error)
		return result
	var scene := document.generate_scene(state) as Node3D
	if scene == null:
		result["erro"] = "O GLB não gerou uma cena 3D."
		return result
	root.add_child(scene)
	var envelope := AABB()
	var meshes := 0
	var triangles := 0
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := part.mesh as ArrayMesh
		if mesh == null or not part.is_visible_in_tree():
			continue
		var box := part.global_transform * mesh.get_aabb()
		envelope = box if meshes == 0 else envelope.merge(box)
		meshes += 1
		for surface in range(mesh.get_surface_count()):
			if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var count := mesh.surface_get_array_index_len(surface)
			if count == 0:
				count = mesh.surface_get_array_len(surface)
			triangles += int(count / 3.0)
	var required: Array[String] = []
	for node: String in entry["nos_de_carroceria"]:
		required.append(node)
	for corner in CORNERS:
		for prefix in PARTS:
			required.append(prefix + "_" + corner)
		if entry["perfil_atual"] == "c02":
			required.append("Upright_" + corner)
	var missing: Array[String] = []
	for node in required:
		if not scene.has_node(NodePath(node)):
			missing.append(node)
	var dimensions := envelope.size
	result["importacao_aprovada"] = meshes > 0 and triangles == int(entry["triangulos"]) and dimensions.is_finite() and dimensions.z > 0.0
	result["malhas"] = meshes
	result["triangulos"] = triangles
	result["triangulos_lod0_perfil_atual"] = entry["lod0_atual"]
	result["dimensoes_m"] = {
		"comprimento": dimensions.z,
		"largura": dimensions.x,
		"altura": dimensions.y,
	}
	result["animacoes"] = state.get_animations().size()
	result["nos_diretos_ausentes_no_contrato_atual"] = missing
	scene.free()
	return result
