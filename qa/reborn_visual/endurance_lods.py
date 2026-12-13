"""Níveis de distância da REV7, com orçamento por painel e montagem intacta."""
from collections import Counter
import json

import bmesh
import bpy
import numpy as np


BUDGETS = (17500, 11400, 7400, 4900)
SOURCE_SHA = "e1f0da9ccc8618c7182d2b9ac404f2bcd3974f3a494c58f0ee3ed0193d6104cf"
PAINT = "APEX · Branco gelo e vermelho de corrida"
GLASS = "APEX · Vidros fumê"
HIDDEN_LABEL = "APEX · Inscrição de origem oculta"
FIN = frozenset({"Main Body.009", "Main Body.023"})
WELD_SPLIT_SEAMS = frozenset({
    "Main Body.003", "Cockpit", "Steering", "Extras",
    "Tyre", "Disk", "Brake",
    "Unterboden", "LCOVER_REAR_SUB0", "LIGHTS_FRONT",
})

# Left/right copies use the same targets. The exposed shell, tyres and glass
# have dedicated targets rather than competing with instruments under the roof.
BODY_TARGETS = {
    "": (100, 65, 34, 22),
    ".001": (96, 62, 40, 32),
    ".002": (100, 52, 28, 22),
    ".003": (1020, 640, 360, 225),
    ".005": (600, 365, 210, 125),
    ".006": (480, 300, 173, 105),
    ".007": (500, 305, 180, 110),
    ".008": (450, 305, 185, 100),
    ".009": (150, 90, 54, 36),
    ".010": (240, 145, 78, 41),
    ".011": (560, 365, 210, 127),
    ".012": (570, 350, 235, 145),
    ".013": (180, 110, 65, 42),
    ".014": (110, 68, 43, 25),
    ".015": (235, 140, 75, 48),
    ".018": (270, 166, 88, 52),
    ".020": (535, 315, 187, 115),
    ".022": (32, 26, 18, 12),
    ".025": (70, 50, 32, 24),
}
BODY_PAIRS = {
    ".031": ".002", ".027": ".005", ".021": ".006", ".017": ".007",
    ".028": ".008", ".023": ".009", ".029": ".010", ".024": ".011",
    ".030": ".014", ".016": ".015", ".019": ".018", ".033": ".022",
}
PART_TARGETS = {
    "Cockpit": (450, 260, 172, 110),
    "Door": (490, 300, 195, 108),
    "Steering": (72, 42, 24, 12),
    "Extras": (235, 128, 71, 45),
    "Air Jacks": (35, 28, 19, 13),
    "Unterboden": (500, 308, 194, 121),
    "Wiper": (72, 44, 28, 15),
    "LCOVER_REAR_SUB0": (260, 172, 110, 75),
    "LCOVER_REAR_SUB0.001": (50, 37, 24, 15),
    "LIGHTS_FRONT": (250, 150, 96, 60),
    "LIGHTS_FRONT.001": (180, 108, 65, 43),
    "Frontlight": (110, 72, 47, 30),
    "Tyre": (480, 380, 285, 210),
    "Disk": (96, 64, 45, 30),
    "Brake": (60, 37, 25, 16),
    "Suspension": (35, 26, 20, 15),
}


def part_role(name):
    if name.startswith("Main Body"):
        suffix = name.removeprefix("Main Body")
        return "exterior", BODY_TARGETS[BODY_PAIRS.get(suffix, suffix)]
    if name in PART_TARGETS:
        return name, PART_TARGETS[name]
    prefix = name.split(" ", 1)[0]
    return prefix, PART_TARGETS[prefix]


def material_mask(name, role, index):
    if role == "Cockpit":
        # The authored windows stay opaque enough at TV distances to read the
        # closed cockpit. Its black inner silhouette remains in Main Body.003.
        return {GLASS}
    if role == "Door":
        names = {GLASS, PAINT, "Carbon"}
        if index <= 1:
            names |= {"black", "Darkgray"}
        return names
    if role == "Steering":
        return {"Griffe", "LCD"} if index == 0 else {"Griffe"}
    if role == "Extras":
        return {"Darkgray", "Metal", "black", "Carbon"} if index == 0 else {"Darkgray", "black"}
    if role == "LCOVER_REAR_SUB0":
        return {"LCOVER_RED"}
    if role == "Unterboden" and index > 0:
        return {"black"}
    if name == "Main Body.003" and index >= 2:
        return {"Dunkelgrau.001", "black", PAINT, "MIRROR"}
    return None


def surfaces(obj, role, index):
    source = obj.data
    allowed = material_mask(obj.name, role, index)
    def selected(name):
        if name == HIDDEN_LABEL:
            return False
        if allowed is None or name in allowed:
            return True
        # Importer may suffix a material because glTF needs both the original
        # body UV channel and the alternate door UV channel for the same paint.
        stem, _, suffix = name.rpartition(".")
        return suffix.isdecimal() and stem in allowed

    excluded = {slot for slot, material in enumerate(source.materials) if not selected(material.name)}
    weld = role in WELD_SPLIT_SEAMS or obj.name in WELD_SPLIT_SEAMS
    floor = role == "Unterboden"
    if not excluded and not weld and not floor:
        return source, []
    sources = list(source.materials)
    patch = source.copy()
    mesh = bmesh.new()
    try:
        mesh.from_mesh(source)
        if excluded or floor:
            z_dist = obj.matrix_world[2]
            faces = [
                face for face in mesh.faces
                if face.material_index in excluded
                or (floor and all(z_dist.dot(vertex.co.to_4d()) > 0.51 for vertex in face.verts))
            ]
            bmesh.ops.delete(mesh, geom=faces, context="FACES")
        if weld:
            # glTF duplicates positions at UV, normal and material seams. Collapse
            # should see the same connected surface while retaining loop UVs.
            bmesh.ops.remove_doubles(mesh, verts=list(mesh.verts), dist=0.000003)
        kept = sorted({face.material_index for face in mesh.faces})
        if not kept:
            raise ValueError(f"Recorte sem superfície: {obj.name}")
        remap = {old: current for current, old in enumerate(kept)}
        for face in mesh.faces:
            face.material_index = remap[face.material_index]
        # Clearing the slots after to_mesh would reset every face to slot 0.
        patch.materials.clear()
        for slot in kept:
            patch.materials.append(sources[slot])
        mesh.to_mesh(patch)
    finally:
        mesh.free()
    patch.update()
    return patch, [sources[slot].name for slot in sorted(excluded)]


def threshold(role, index):
    if role == "Tyre":
        return 0.004
    if role in {"exterior", "Door", "LIGHTS_FRONT", "LIGHTS_FRONT.001"}:
        return (0.010, 0.013, 0.016, 0.022)[index]
    return (0.020, 0.026, 0.036, 0.045)[index]


def choose(obj, source, role, requested, index, api):
    obj.data = source
    count, materials, low, high = api.stats(source, obj.matrix_world)
    if count <= requested:
        return source, count, 0., ""
    anchors = api.anchor_vertices(source, obj.matrix_world)
    group = obj.vertex_groups.new(name="APEX LOD anchors")
    group.add(anchors, 1.0, "REPLACE")
    limit = threshold(role, index)
    part = api.Part(obj, source, count, materials, low, high, 1, 1., limit, group.name)
    try:
        issue = ""
        for factor in (1., 1.36, 1.8, 2.4, 3.2, 4.5):
            candidate = api.reduced_mesh(part, min(1., requested * factor / count))
            candidate.validate(clean_customdata=False)
            if candidate.polygons:
                actual, slots, small, large = api.stats(candidate, obj.matrix_world)
                error = float(max(abs(small - low).max(), abs(large - high).max()))
                if slots == materials and error <= limit:
                    return candidate, actual, error, issue
                issue = "materiais" if slots != materials else "limites"
            else:
                issue = "malha vazia"
            bpy.data.meshes.remove(candidate)
        return source, count, 0., issue
    finally:
        obj.vertex_groups.remove(group)


def fin_profile(obj, index, api):
    """Trace both vertical edges of each real fin panel before reducing it."""
    source = obj.data
    coords = np.empty((len(source.vertices), 3), np.float32)
    source.vertices.foreach_get("co", coords.ravel())
    transform = np.asarray(obj.matrix_world, np.float64)
    points = coords @ transform[:3, :3].T + transform[:3, 3]
    low, high = points.min(axis=0), points.max(axis=0)
    if high[0] - low[0] > 0.013:
        raise ValueError(f"Painel da aleta fora do plano esperado: {obj.name}")
    edges = np.empty((len(source.edges), 2), np.int32)
    source.edges.foreach_get("vertices", edges.ravel())
    first, last = points[edges].transpose(1, 0, 2)
    start = np.minimum(first[:, 1], last[:, 1])
    end = np.maximum(first[:, 1], last[:, 1])
    dy = last[:, 1] - first[:, 1]
    stations = np.unique(np.r_[np.linspace(low[1], high[1], 681),
                                points[points[:, 2].argmin(), 1], points[points[:, 2].argmax(), 1]])
    rail = []
    for y in stations:
        active = (start <= y) & (y <= end)
        transverse = active & (np.abs(dy) > 1e-12)
        flat = active & ~transverse
        spans = (y - first[transverse, 1]) / dy[transverse]
        intersections = np.r_[first[transverse, 2] + spans * (last[transverse, 2] - first[transverse, 2]),
                              first[flat, 2], last[flat, 2]]
        if not len(intersections):
            raise ValueError(f"Trecho desconectado da aleta: {obj.name}")
        rail.append((intersections.min(), intersections.max()))
    rail = np.asarray(rail)
    selected = {0, len(stations) - 1, int(rail[:, 0].argmin()), int(rail[:, 1].argmax())}
    tolerance = (0.0028, 0.004, 0.007, 0.010)[index]
    while True:
        ordered = sorted(selected)
        fit = np.column_stack([np.interp(stations, stations[ordered], rail[ordered, edge]) for edge in (0, 1)])
        delta = np.max(np.abs(fit - rail), axis=1)
        station = int(delta.argmax())
        error = float(delta[station])
        if error <= tolerance or len(selected) >= 72:
            break
        selected.add(station)
    inside, outside = sorted((low[0], high[0]), key=abs)
    vertices = []
    for station in sorted(selected):
        y = stations[station]
        bottom, top = rail[station]
        vertices.extend(((inside, y, bottom), (outside, y, bottom), (outside, y, top), (inside, y, top)))
    invert = np.linalg.inv(transform)
    local = np.asarray(vertices) @ invert[:3, :3].T + invert[:3, 3]
    faces = []
    for a in range(0, len(vertices) - 4, 4):
        for i in range(3):
            face = (a+i, a+i+4, a+i+5, a+i+1)
            if i != 1 or (vertices[a+2][2] - vertices[a+1][2] + vertices[a+6][2] - vertices[a+5][2]) > 1e-8:
                faces.append(face if outside > inside else tuple(reversed(face)))
    mesh = bpy.data.meshes.new(source.name + " · contorno da aleta")
    mesh.from_pydata(local.tolist(), [], faces)
    mesh.materials.append(source.materials[0])
    mesh.validate(clean_customdata=False)
    count, _, small, large = api.stats(mesh, obj.matrix_world)
    deviation = float(max(abs(small - low).max(), abs(large - high).max()))
    if error > 0.025 or deviation > 0.001:
        raise ValueError(f"Desvio da aleta {obj.name}: perfil={error:.5f} m, caixa={deviation:.5f} m")
    return mesh, count, deviation, ""


def reproject_paint(obj):
    """Use the authored common atlas coordinates after collapse moves vertices."""
    mesh = obj.data
    materials = [material for material in mesh.materials if material.name.startswith(PAINT)]
    if not materials:
        return False
    layers = {
        node.uv_map
        for material in materials
        for node in material.node_tree.nodes
        if node.type == "UVMAP"
    }
    if not layers or not all(mesh.uv_layers.get(name) for name in layers):
        raise ValueError(f"A pintura perdeu sua camada UV: {obj.name}")
    vertices = np.empty((len(mesh.vertices), 3), np.float32)
    mesh.vertices.foreach_get("co", vertices.ravel())
    indices = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", indices)
    matrix = np.asarray(obj.matrix_world, np.float64)
    points = vertices @ matrix[:3, :3].T + matrix[:3, 3]
    coordinates = np.column_stack(((points[:, 0] + 1.12) / 2.24,
                                   (points[:, 1] - 1.574 + 4.00) / 5.20))
    texture = coordinates[indices].astype(np.float32).ravel()
    for layer in layers:
        mesh.uv_layers[layer].uv.foreach_set("vector", texture)
    return True


def build_imported(source, output, budgets, source_hash, source_doc, api):
    if source_hash != SOURCE_SHA:
        raise ValueError("O perfil Endurance requer a fonte REV7 catalogada")
    objects = sorted(bpy.context.scene.objects, key=lambda obj: obj.name)
    original = {obj: obj.data for obj in objects if obj.type == "MESH"}
    stable = api.signatures(objects)
    provenance = api.credits(source_hash)
    lods = []
    previous = {}
    persistent_meshes = set()
    for index, budget in enumerate(budgets):
        budget_scale = budget / BUDGETS[index]
        actual = {}
        deviations = {}
        removed = {}
        protected = {}
        painted = []
        for obj, mesh in original.items():
            obj.data = mesh
            role, targets = part_role(obj.name)
            prepared, culled = surfaces(obj, role, index)
            target = max(3, round(targets[index] * budget_scale))
            if obj.name in FIN:
                candidate, count, error, issue = fin_profile(obj, index, api)
            else:
                candidate, count, error, issue = choose(obj, prepared, role, target, index, api)
            if obj.name in previous and count > previous[obj.name][1]:
                if candidate != prepared:
                    bpy.data.meshes.remove(candidate)
                candidate, count, error, culled = previous[obj.name]
                issue = "LOD anterior mais leve"
            elif candidate != mesh:
                persistent_meshes.add(candidate)
            obj.data = candidate
            if candidate != mesh and reproject_paint(obj):
                painted.append(obj.name)
            if prepared not in (mesh, candidate):
                bpy.data.meshes.remove(prepared)
            actual[obj.name] = count
            deviations[obj.name] = error
            if issue:
                protected[obj.name] = issue
            if culled:
                removed[obj.name] = culled
            previous[obj.name] = (candidate, count, error, culled)
        bpy.context.view_layer.update()
        api.assert_transforms(stable, api.signatures(objects))
        destination = output / f"apex-reborn-lod{index}.glb"
        bpy.ops.export_scene.gltf(filepath=str(destination), export_animations=False,
                                  export_lights=False, export_cameras=False)
        description = api.copy_attribution(
            source_doc["asset"], {**provenance, "apex_previa_lod": index,
                                   "sha256_fonte_apex": source_hash}, destination,
        )
        if not stable.keys() <= {node.get("name") for node in description["nodes"]}:
            raise ValueError("A montagem Endurance perdeu nós durante a exportação")
        if api.exported_counts(description) != Counter(actual):
            raise ValueError("A contagem de triângulos Endurance divergiu na exportação")
        total = sum(actual.values())
        lods.append({
            "lod": index, "arquivo": destination.name, "sha256": api.digest(destination),
            "triangulos": total, "orcamento": budget, "dentro_do_orcamento": total <= budget,
            "desvio_max_caixa_m": max(deviations.values()), "malhas_com_protecao": protected,
            "maiores_desvios_por_malha_m": dict(sorted(deviations.items(), key=lambda entry: -entry[1])[:8]),
            "materiais_internos_ou_ocultos_omitidos": removed,
            "malhas_com_atlas_reprojetado": painted,
        })
        print(f"Endurance LOD{index}: {total:,} / {budget:,} triângulos", flush=True)
    for obj, mesh in original.items():
        obj.data = mesh
    for mesh in persistent_meshes:
        bpy.data.meshes.remove(mesh)
    if api.digest(source) != source_hash:
        raise ValueError("O GLB fonte Endurance foi alterado")
    (output / "geracao-lods.json").write_text(json.dumps({
        "perfil": "e04", "arquivo_fonte": source.name, "sha256_fonte": source_hash,
        "malhas": len(original), "nos_originais": len(stable),
        "triangulos_fonte": sum(api.exported_counts(source_doc).values()), "niveis": lods,
    }, ensure_ascii=False, indent=2) + "\n")
