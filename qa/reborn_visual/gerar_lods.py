"""Baixa a densidade dos GLBs REBORN mantendo a montagem original.

Exemplo:
    blender -b --python-exit-code 1 -P qa/reborn_visual/gerar_lods.py -- \
        carro.glb /tmp/lods --perfil c02

Os resultados são candidatos para inspeção. O relatório registra o orçamento,
os desvios das caixas e os componentes que precisaram receber mais triângulos.
O arquivo fonte nunca é escrito.
"""
from argparse import ArgumentParser
from collections import Counter
from dataclasses import dataclass
from hashlib import file_digest
import json
from math import ceil
from pathlib import Path
import struct
import sys

import bpy
import numpy as np


BUDGETS = {
    "c02": (31000, 16000, 9000, 4800),
    "e04": (25500, 14000, 8500, 5200),
    "rc3": (28000, 15500, 9000, 5400),
}
WHEEL_WORDS = (
    "wheel", "rim", "tyre", "tire", "roda ", "pivô de roda", "pneu", "cubo",
)
BODY_WORDS = (
    "body", "carroceria", "sidepod", "frente", "dianteiro", "aero",
    "wing", "asa", "fender", "diffuser", "difusor", "door", "glass",
)
CABIN_WORDS = (
    "cockpit_hr", "steer_hr", "dashboard", "steering wheel", "instrumentos",
    "cinture_", "cinto", "seats_carbon", "int_carbon",
)
MAX_BOX_ERROR_M = 0.016
MAX_WHEEL_BOX_ERROR_M = 0.009
R07_SHA = "0cdaaff1c029427bd25fa857fa0000ae5b72b8c65542bcc39d74d48b5a3a7827"
DRS_PARTS = {"DRS_Flap", "DRS_Linkage", "DRS_Actuator"}


@dataclass
class Part:
    obj: object
    source: object
    triangles: int
    materials: frozenset[int]
    low: np.ndarray
    high: np.ndarray
    minimum: int
    weight: float
    box_limit: float
    protect: str


def digest(path):
    with path.open("rb") as stream:
        return file_digest(stream, "sha256").hexdigest()


def glb_json(path):
    with path.open("rb") as stream:
        identifier, version, length, size, chunk = struct.unpack("<4sIII4s", stream.read(20))
        if (identifier, version, length, chunk) != (b"glTF", 2, path.stat().st_size, b"JSON"):
            raise ValueError(f"Formato GLB inválido: {path}")
        description = json.loads(stream.read(size))
        return description, stream.read()


def copy_attribution(asset, metadata, destination):
    doc, body = glb_json(destination)
    for key in ("copyright", "extras"):
        if key in asset:
            doc["asset"][key] = asset[key]
    extras = doc["asset"].setdefault("extras", {})
    extras.update(metadata)
    description = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode()
    description += b" " * (-len(description) % 4)
    total = 20 + len(description) + len(body)
    destination.write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, total, len(description), b"JSON")
        + description
        + body
    )
    return doc


def credits(source_hash):
    manifest = Path(__file__).with_name("candidatos.json")
    if not manifest.exists():
        return {}
    for item in json.loads(manifest.read_text())["modelos"]:
        if item["sha256"] == source_hash:
            return {key: item[key] for key in ("creditos", "origem", "licenca_da_fonte")}
    return {}


def lineage(obj):
    names = []
    node = obj
    while node is not None:
        names.append(node.name)
        node = node.parent
    return "/".join(reversed(names)).casefold()


def stats(mesh, object_matrix):
    mesh.calc_loop_triangles()
    used = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", used)
    vertices = np.empty(3 * len(mesh.vertices), np.float32)
    mesh.vertices.foreach_get("co", vertices)
    points = vertices.reshape(-1, 3)[used]
    transform = np.asarray(object_matrix, dtype=np.float64)
    points = points @ transform[:3, :3].T + transform[:3, 3]
    low, high = np.min(points, axis=0), np.max(points, axis=0)
    slots = np.empty(len(mesh.polygons), np.int32)
    mesh.polygons.foreach_get("material_index", slots)
    return len(mesh.loop_triangles), frozenset(np.unique(slots)), low, high


def anchor_vertices(mesh, object_matrix):
    """Lock spatial extents and at least one real triangle per material and side."""
    triangles = np.empty((len(mesh.loop_triangles), 3), np.int32)
    mesh.loop_triangles.foreach_get("vertices", triangles.ravel())
    slot = np.empty(len(triangles), np.int32)
    mesh.loop_triangles.foreach_get("material_index", slot)
    coordinates = np.empty((len(mesh.vertices), 3), np.float32)
    mesh.vertices.foreach_get("co", coordinates.ravel())
    matrix = np.asarray(object_matrix)
    points = coordinates @ matrix[:3, :3].T + matrix[:3, 3]

    used = np.unique(triangles)
    pts = points[used]
    protected = set(used[np.r_[pts.argmin(axis=0), pts.argmax(axis=0)]].tolist())
    corners = points[triangles]
    cross = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    areas = np.einsum("ij,ij->i", cross, cross)
    x = corners[:, :, 0].mean(axis=1)
    for material in np.unique(slot):
        available = np.flatnonzero(slot == material)
        protected.update(triangles[available[np.argmax(areas[available])]].tolist())
        left = available[x[available] < -0.006]
        right = available[x[available] > 0.006]
        if len(left) and len(right):
            for side in (left, right):
                protected.update(triangles[side[np.argmax(areas[side])]].tolist())
    return sorted(protected)


def part_records():
    parts = []
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH" or not obj.data.polygons:
            continue
        if obj.data.users > 1:
            obj.data = obj.data.copy()
        mesh = obj.data
        triangles, materials, low, high = stats(mesh, obj.matrix_world)
        path = lineage(obj)
        paint_names = " ".join(slot.name.casefold() for slot in obj.material_slots)
        wheel = any(word in path for word in WHEEL_WORDS)
        cabin = any(word in path or word in paint_names for word in CABIN_WORDS)
        body = any(word in path or word in paint_names for word in BODY_WORDS)
        # Treat wheel, brake, chassis and other scene instances independently,
        # even when they share a Blender Mesh datablock.
        if wheel:
            weight = 1.55
            reserve = 32
        elif cabin:
            weight = 0.36
            reserve = 12
        elif body:
            weight = 1.8
            reserve = 28
        else:
            weight = 0.82
            reserve = 16
        minimum = min(triangles, max(reserve, 8 * len(materials)))
        protection = ""
        if obj.name in DRS_PARTS:
            minimum = triangles
        elif minimum < triangles:
            anchors = anchor_vertices(mesh, obj.matrix_world)
            minimum = min(triangles, max(minimum, 2 * len(anchors)))
            if minimum < triangles:
                group = obj.vertex_groups.new(name="APEX LOD anchors")
                group.add(anchors, 1.0, "REPLACE")
                protection = group.name
        parts.append(Part(
            obj, mesh, triangles, materials, low, high, minimum, weight,
            MAX_WHEEL_BOX_ERROR_M if wheel else MAX_BOX_ERROR_M, protection,
        ))
    return parts


def allocate(parts, budget):
    minimum_sum = sum(part.minimum for part in parts)
    if minimum_sum >= budget:
        return [part.minimum for part in parts]
    if sum(part.triangles for part in parts) <= budget:
        return [part.triangles for part in parts]
    weights = np.array([part.weight * part.triangles ** 0.73 for part in parts])
    minima = np.array([part.minimum for part in parts])
    maxima = np.array([part.triangles for part in parts])
    lo = 0.0
    hi = float(np.max((maxima - minima) / weights))
    for _ in range(28):
        mid = (lo + hi) * 0.5
        proposal = np.minimum(maxima, minima + mid * weights)
        if sum(proposal) > budget:
            hi = mid
        else:
            lo = mid
    desired = np.minimum(maxima, minima + lo * weights)
    allocated = desired.astype(int)
    missing = budget - sum(allocated)
    for index in np.argsort(-(desired - allocated)):
        if missing <= 0:
            break
        if allocated[index] < maxima[index]:
            allocated[index] += 1
            missing -= 1
    return allocated.tolist()


def reduced_mesh(part, ratio):
    obj = part.obj
    modifier = obj.modifiers.new("Decimate LOD", "DECIMATE")
    modifier.decimate_type = "COLLAPSE"
    modifier.use_collapse_triangulate = True
    modifier.ratio = ratio
    if part.protect:
        # With an inverted group, marked vertices have weight zero, which
        # prevents collapse of the edges incident to those vertices.
        modifier.vertex_group = part.protect
        modifier.invert_vertex_group = True
        modifier.vertex_group_factor = 0.001
    try:
        evaluation = bpy.context.evaluated_depsgraph_get()
        evaluated = obj.evaluated_get(evaluation)
        return bpy.data.meshes.new_from_object(
            evaluated, preserve_all_data_layers=True, depsgraph=evaluation,
        )
    finally:
        obj.modifiers.remove(modifier)


def simplify(part, requested):
    if requested >= part.triangles:
        return part.source, part.triangles, 0.0, ""
    ratio = requested / part.triangles
    issue = ""
    for _ in range(5):
        mesh = reduced_mesh(part, ratio)
        # glTF runs the same geometry validation. Clean collapse artifacts
        # here so the checks below describe the geometry that will ship.
        mesh.validate(clean_customdata=False)
        if mesh.polygons:
            n, slots, low, high = stats(mesh, part.obj.matrix_world)
            deviation = float(max(np.max(np.abs(low - part.low)), np.max(np.abs(high - part.high))))
            missing = part.materials - slots
            if not missing and deviation <= part.box_limit:
                return mesh, n, deviation, issue
            issue = "materiais" if missing else "limites"
        else:
            issue = "malha vazia"
        bpy.data.meshes.remove(mesh)
        ratio = min(1.0, max(ratio * 1.75, ratio + 0.025))
        if ratio >= 1.0:
            break
    return part.source, part.triangles, 0.0, issue


def signatures(objects):
    return {
        obj.name: (obj.parent.name if obj.parent else None, np.asarray(obj.matrix_world).copy())
        for obj in objects
    }


def assert_transforms(before, after):
    assert before.keys() == after.keys(), "O conjunto de nós Blender mudou"
    for name, (original_parent, original_transform) in before.items():
        parent, transform = after[name]
        if parent != original_parent or not np.array_equal(transform, original_transform):
            raise ValueError(f"Montagem ou matriz alterada: {name}")


def exported_counts(doc):
    summary = Counter()
    for node in doc["nodes"]:
        if "mesh" not in node:
            continue
        for primitive in doc["meshes"][node["mesh"]]["primitives"]:
            accessor = (
                primitive["indices"] if "indices" in primitive
                else primitive["attributes"]["POSITION"]
            )
            mode = primitive.get("mode", 4)
            if mode != 4:
                raise ValueError(f"Primitiva não triangular no GLB: {mode}")
            summary[node["name"]] += doc["accessors"][accessor]["count"] // 3
    return summary


def build(source, output, profile, budgets):
    if source.resolve().parent == output.resolve():
        raise ValueError("Use uma pasta de saída separada do GLB original")
    output.mkdir(parents=True, exist_ok=True)
    source_hash = digest(source)
    source_doc, _ = glb_json(source)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source.resolve()))
    bpy.context.view_layer.update()
    sys.path.insert(0, str(Path(__file__).parent))
    if profile == "rc3":
        import gt_lods

        if source_hash == gt_lods.GT_SHA:
            return gt_lods.build_imported(source, output, budgets or gt_lods.GT_BUDGETS,
                                          source_hash, source_doc, api=sys.modules[__name__])
    if profile == "e04":
        import endurance_lods

        if source_hash == endurance_lods.SOURCE_SHA:
            return endurance_lods.build_imported(source, output, budgets or endurance_lods.BUDGETS,
                                                 source_hash, source_doc, api=sys.modules[__name__])
    if profile == "c02" and source_hash == R07_SHA:
        from monoposto_drs import extract_drs_flap

        extract_drs_flap(bpy.data.objects["Conjunto traseiro"])
        bpy.context.view_layer.update()
    budgets = budgets or BUDGETS[profile]
    stable = signatures(bpy.context.scene.objects)
    parts = part_records()
    if not parts:
        raise ValueError("O GLB não contém malhas para preparar")
    provenance = credits(source_hash)
    totals = []
    previous = {}
    temporary = []
    for index, budget in enumerate(budgets):
        requested = allocate(parts, budget)
        actual = {}
        deviations = {}
        protection = {}
        for part, target in zip(parts, requested, strict=True):
            mesh, count, error, issue = simplify(part, target)
            if mesh != part.source:
                temporary.append(mesh)
            name = part.obj.name
            if name in previous and count > previous[name][1]:
                mesh, count, error = previous[name]
                issue = "LOD anterior mais leve"
            previous[name] = (mesh, count, error)
            actual[name] = count
            deviations[name] = error
            if issue:
                protection[name] = issue
            part.obj.data = mesh
        bpy.context.view_layer.update()
        assert_transforms(stable, signatures(bpy.context.scene.objects))
        destination = output / f"apex-reborn-lod{index}.glb"
        bpy.ops.export_scene.gltf(
            filepath=str(destination),
            export_animations=False,
            export_lights=False,
            export_cameras=False,
        )
        doc = copy_attribution(
            source_doc["asset"], {**provenance, "apex_previa_lod": index, "sha256_fonte_apex": source_hash},
            destination,
        )
        names = {node.get("name") for node in doc["nodes"]}
        if not stable.keys() <= names:
            missing = sorted(stable.keys() - names)
            raise ValueError(f"Nós ausentes na exportação: {missing}")
        counted = exported_counts(doc)
        if counted != Counter(actual):
            raise ValueError("A geometria exportada não corresponde às malhas simplificadas")
        total = sum(actual.values())
        detail = {
            "lod": index,
            "arquivo": destination.name,
            "sha256": digest(destination),
            "triangulos": total,
            "orcamento": budget,
            "dentro_do_orcamento": total <= budget,
            "desvio_max_caixa_m": max(deviations.values(), default=0.0),
            "malhas_com_protecao": protection,
            "maiores_desvios_por_malha_m": dict(
                sorted(deviations.items(), key=lambda pair: -pair[1])[:8]
            ),
        }
        totals.append(detail)
        print(f"LOD{index}: {total:,} triângulos / {budget:,}", flush=True)
        for part in parts:
            part.obj.data = part.source
    for mesh in temporary:
        bpy.data.meshes.remove(mesh)
    assert digest(source) == source_hash, "A fonte foi alterada"
    summary = {
        "perfil": profile,
        "arquivo_fonte": source.name,
        "sha256_fonte": source_hash,
        "malhas": len(parts),
        "nos_originais": len(stable),
        "triangulos_fonte": sum(part.triangles for part in parts),
        "niveis": totals,
    }
    (output / "geracao-lods.json").write_text(
        json.dumps(summary, indent=2, ensure_ascii=False) + "\n"
    )


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("glb", type=Path)
    parser.add_argument("saida", type=Path)
    parser.add_argument("--perfil", choices=BUDGETS, required=True)
    parser.add_argument("--orcamentos", type=int, nargs=4)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    budgets = args.orcamentos
    if budgets and (any(n <= 0 for n in budgets) or sorted(budgets, reverse=True) != budgets):
        parser.error("Use quatro orçamentos positivos em ordem decrescente")
    build(args.glb, args.saida, args.perfil, budgets)


if __name__ == "__main__":
    main()
