"""Prepare runtime geometry for the exact APEX GT REV2 visual source."""

from collections import defaultdict
from dataclasses import replace
import json
from math import cos, pi, sin

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np


GT_SHA = "1e315b8f458f25c192d0df214be139646a6d5b7e59fddc5138909fcb63f88a45"
GT_BUDGETS = (16500, 10300, 6500, 4000)
_SHELL = {"Object_292", "Object_191", "Object_234"}
_GLASS = {"Object_185", "Object_228", "Object_286"}
_CABIN_CONTROLS = {
    "Object_434",  # Roll cage.
    "Object_590",  # Seat.
    "Object_601",  # Steering surface.
    "Object_416",  # Dashboard.
}
_SKIPPABLE_CABIN = ("cockpit_hr_", "cinture_off_")
_ANTENNA = "APEX GT · Antena"
_TEXTURE_LIMITS = (None, 2048, 1024, 512)


def _boundary_samples(parts, source_doc):
    """Count exterior first hits from sampled views with glass omitted as an occluder."""
    transparent = {
        material["name"] for material in source_doc["materials"]
        if material.get("alphaMode", "OPAQUE") != "OPAQUE"
    }
    vertices, faces, owners = [], [], []
    for part in parts:
        obj, mesh = part.obj, part.source
        slots = [material is not None and material.name in transparent for material in mesh.materials]
        mesh.calc_loop_triangles()
        offset = len(vertices)
        collidable = [
            triangle for triangle in mesh.loop_triangles
            if not slots or not slots[triangle.material_index]
        ]
        if not collidable:
            continue
        vertices.extend(obj.matrix_world @ vertex.co for vertex in mesh.vertices)
        faces.extend(tuple(offset + index for index in triangle.vertices) for triangle in collidable)
        owners.extend([obj.name] * len(collidable))
    tree = BVHTree.FromPolygons(vertices, faces, all_triangles=True)
    lower = np.min([part.low for part in parts], axis=0)
    upper = np.max([part.high for part in parts], axis=0)
    center = Vector((lower + upper) / 2)
    corners = [
        Vector((x, y, z)) - center
        for x in (lower[0], upper[0])
        for y in (lower[1], upper[1])
        for z in (lower[2], upper[2])
    ]
    directions = [
        Vector((cos(e) * cos(a), cos(e) * sin(a), sin(e)))
        for e in (.10, .35, .69, 1.12)
        for a in (2 * pi * n / 12 for n in range(12))
    ]
    directions.append(Vector((0, 0, 1)))
    result = defaultdict(int)
    width, height = 112, 66
    for outward in directions:
        right = Vector((0, 0, 1)).cross(outward)
        right = right.normalized() if right.length else Vector((1, 0, 0))
        up = outward.cross(right).normalized()
        projected_x = [p.dot(right) for p in corners]
        projected_y = [p.dot(up) for p in corners]
        low_x, high_x = min(projected_x), max(projected_x)
        low_y, high_y = min(projected_y), max(projected_y)
        start = center + outward * 8 + right * low_x + up * low_y
        stride_x = right * ((high_x - low_x) / width)
        stride_y = up * ((high_y - low_y) / height)
        for j in range(height):
            ray = start + stride_y * (j + .5) + stride_x * .5
            for _ in range(width):
                _, _, face, _ = tree.ray_cast(ray, -outward, 16)
                if face is not None:
                    result[owners[face]] += 1
                ray += stride_x
    return result, {"vistas": len(directions), "raios": len(directions) * width * height}


def _split_antenna():
    """Separate the two antenna shells from their otherwise unrelated mechanics mesh."""
    obj = bpy.data.objects["Object_295"]
    source = obj.data
    positions = np.array([obj.matrix_world @ vertex.co for vertex in source.vertices])
    _, position_ids = np.unique(np.round(positions, 5), axis=0, return_inverse=True)
    parent = np.arange(position_ids.max() + 1)

    def group(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for face in source.polygons:
        a, b, c = position_ids[list(face.vertices)]
        shared = group(a)
        parent[group(b)] = shared
        parent[group(c)] = shared
    aerials = {group(i) for i in position_ids[positions[:, 2] > 1.19]}
    antennas = {
        face.index for face in source.polygons
        if group(position_ids[face.vertices[0]]) in aerials
    }
    if len(antennas) != 122:
        raise ValueError(f"A antena GT deveria ter 122 faces, encontrada: {len(antennas)}")
    targets = []
    for keep_antenna in (False, True):
        data = source.copy()
        bm = bmesh.new()
        bm.from_mesh(data)
        delete = [face for face in bm.faces if (face.index in antennas) != keep_antenna]
        bmesh.ops.delete(bm, geom=delete, context="FACES")
        bm.to_mesh(data)
        bm.free()
        targets.append(data)
    obj.data = targets[0]
    antenna = obj.copy()
    antenna.data = targets[1]
    antenna.name = _ANTENNA
    bpy.context.scene.collection.objects.link(antenna)
    bpy.context.view_layer.update()


def _parts(api):
    result = []
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH" or not obj.data.polygons:
            continue
        mesh = obj.data
        triangles, material, low, high = api.stats(mesh, obj.matrix_world)
        path = api.lineage(obj)
        name = obj.name
        if name == _ANTENNA:
            category, weight, minimum = "antena", .1, triangles
        elif name in _SHELL:
            category, weight, minimum = "carroceria", (5.6 if name == "Object_292" else 2.2), 36
        elif name in _GLASS:
            category, weight, minimum = "vidros", 1.6, 12
        elif name == "Object_295":
            category, weight, minimum = "mecanica_exterior", .50, 14
        elif "geo_tire_" in path:
            category, weight, minimum = "pneu", 2.6, 40
        elif "geo_rim_" in path:
            category, weight, minimum = "aro", 1.3, 22
        elif any(tag in path for tag in ("/disc_", "/susp_")):
            category, weight, minimum = "freio", .45, 8
        elif any(tag in path for tag in _SKIPPABLE_CABIN):
            category, weight, minimum = "cabine", .25, 6
        elif any(tag in path for tag in ("/door_l_", "/door_r_")):
            category, weight, minimum = "porta", .38, 6
        else:
            category, weight, minimum = "detalhe", .8, 8
        protection = ""
        if category in {"carroceria", "vidros", "pneu", "aro", "mecanica_exterior"} and triangles > minimum:
            anchors = api.anchor_vertices(mesh, obj.matrix_world)
            group = obj.vertex_groups.new(name="APEX LOD principal")
            group.add(anchors, 1.0, "REPLACE")
            protection = group.name
            minimum = max(minimum, 2 * len(anchors))
        floor = min(triangles, max(minimum, 5 * len(material)))
        if category == "pneu":
            limit = .009
        elif category in {"carroceria", "vidros", "aro"}:
            limit = .019
        elif category == "mecanica_exterior":
            # Internal rods and hidden connectors reach outside this object's local
            # envelope; validate the silhouette on the assembled car instead.
            limit = .65
        elif category == "cabine":
            limit = .12 if name in _CABIN_CONTROLS else .32
        elif category == "porta":
            limit = .15
        else:
            limit = .045
        result.append((api.Part(obj, mesh, triangles, material, low, high,
                                floor, weight, limit, protection), category))
    return result


def _select(records, visibility, lod):
    included, omitted = [], []
    for part, category in records:
        name = part.obj.name
        if category == "cabine" and name not in _CABIN_CONTROLS and not visibility[name]:
            # Keep transmissive glass in the assembly. It was deliberately
            # excluded from the occluder so every opaque cabin sample sees through it.
            if not any(material is not None and "vidro" in material.name.casefold()
                       for material in part.source.materials):
                omitted.append(name)
                continue
        limit = part.box_limit
        if lod:
            limit *= 1 + .30 * lod
        included.append(replace(part, box_limit=limit))
    return included, omitted


def _rigid_group(obj):
    """Find the closest existing parent with a shared rigid runtime transform."""
    current = obj.parent
    while current:
        name = current.name.casefold()
        if name.startswith(("main_body_", "door_l_", "door_r_", "steer_hr_",
                            "cockpit_hr_", "cinture_off_", "wiper_")):
            return current
        current = current.parent
    return None


def _batch(parts, empty):
    """Combine same-material draw calls inside one rigid branch, retaining old transform nodes."""
    groups = defaultdict(list)
    for part in parts:
        obj = part.obj
        anchor = _rigid_group(obj)
        if anchor is None or len(obj.data.materials) != 1 or obj.data.shape_keys:
            continue
        material = obj.data.materials[0]
        if material is None:
            continue
        uv_schema = tuple(layer.name for layer in obj.data.uv_layers)
        groups[(anchor, material, uv_schema)].append(obj)

    batches = []
    owned_meshes = []
    for (anchor, material, _uv), objects in groups.items():
        if len(objects) < 2:
            continue
        copies = []
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            replica = obj.copy()
            replica.data = obj.data.copy()
            owned_meshes.append(replica.data)
            bpy.context.scene.collection.objects.link(replica)
            replica.select_set(True)
            copies.append(replica)
        active = copies[0]
        bpy.context.view_layer.objects.active = active
        before = sum(len(o.data.polygons) for o in copies)
        bpy.ops.object.join()
        if len(active.data.polygons) != before:
            raise ValueError(f"Agrupamento alterou faces em {anchor.name}/{material.name}")
        active.name = f"APEX LOD · {anchor.name} · {material.name}"
        for obj in objects:
            obj.data = empty
        batches.append(active)
    return batches, owned_meshes


def _keep_mechanics_inside_source(mesh, part):
    # A quadric collapse on the sparsest model can overshoot the lower edge
    # of a mechanical part. Retain the original floor clearance.
    if mesh == part.source or part.obj.name != "Object_295":
        return 0
    XYZ = np.empty((len(mesh.vertices), 3), np.float32)
    mesh.vertices.foreach_get("co", XYZ.ravel())
    matrix = np.asarray(part.obj.matrix_world, dtype=np.float64)
    points = XYZ @ matrix[:3, :3].T + matrix[:3, 3]
    below = points[:, 2] < part.low[2]
    points[below, 2] = part.low[2]
    if below.any():
        local = (points - matrix[:3, 3]) @ np.linalg.inv(matrix[:3, :3]).T
        mesh.vertices.foreach_set("co", np.asarray(local, dtype=np.float32).ravel())
        mesh.update()
    return int(below.sum())


def _limit_texture_resolution(lod):
    limit = _TEXTURE_LIMITS[lod]
    if limit is None:
        return
    for image in bpy.data.images:
        width, height = image.size
        largest = max(width, height)
        if image.source != "FILE" or largest <= limit:
            continue
        factor = limit / largest
        image.scale(max(1, round(width * factor)), max(1, round(height * factor)))
        image.pack()


def build_imported(source, output, budgets, source_hash, source_doc, api):
    """Generate four GT LODs with an already imported, exact REV2 source."""
    if source_hash != GT_SHA:
        raise ValueError("A otimização GT exige o GLB REV2 registrado")
    _split_antenna()
    records = _parts(api)
    visibility, sample = _boundary_samples([part for part, _ in records], source_doc)
    stable = tuple(bpy.context.scene.objects)
    transforms = api.signatures(stable)
    provenance = api.credits(source_hash)
    original_low = np.min([part.low for part, _ in records], axis=0)
    original_high = np.max([part.high for part, _ in records], axis=0)
    empty = bpy.data.meshes.new("APEX LOD sem malha visível")
    baseline = {}
    levels = []
    disposable = []
    for lod, budget in enumerate(budgets):
        parts, omitted = _select(records, visibility, lod)
        for part, _ in records:
            part.obj.data = empty
        selected = api.allocate(parts, budget)
        counts, deviations, protect = {}, {}, {}
        lows, highs = [], []
        restored_clearance = 0
        for part, requested in zip(parts, selected, strict=True):
            part.obj.data = part.source
            mesh, triangles, deviation, issue = api.simplify(part, requested)
            if mesh != part.source:
                disposable.append(mesh)
                restored_clearance += _keep_mechanics_inside_source(mesh, part)
            name = part.obj.name
            if name in baseline and triangles > baseline[name][1]:
                mesh, triangles, deviation = baseline[name]
                issue = "LOD anterior mais leve"
            baseline[name] = mesh, triangles, deviation
            counts[name], deviations[name] = triangles, deviation
            if issue:
                protect[name] = issue
            part.obj.data = mesh
            _, _, lo, hi = api.stats(mesh, part.obj.matrix_world)
            lows.append(lo)
            highs.append(hi)
        envelope_error = float(max(np.max(np.abs(np.min(lows, axis=0) - original_low)),
                                   np.max(np.abs(np.max(highs, axis=0) - original_high))))
        if envelope_error > .019:
            raise ValueError(
                f"Envelope GT variou {envelope_error:.3f} m no LOD{lod}: "
                f"fonte {original_low}/{original_high}, resultado {np.min(lows, axis=0)}/{np.max(highs, axis=0)}; "
                f"mínimos da fonte {[min(records, key=lambda p: p[0].low[i])[0].obj.name for i in range(3)]}, "
                f"máximos da fonte {[max(records, key=lambda p: p[0].high[i])[0].obj.name for i in range(3)]}"
            )
        batched, clones = _batch(parts, empty)
        bpy.context.view_layer.update()
        api.assert_transforms(transforms, api.signatures(stable))
        dest = output / f"apex-reborn-lod{lod}.glb"
        _limit_texture_resolution(lod)
        bpy.ops.export_scene.gltf(filepath=str(dest), export_animations=False,
                                 export_lights=False, export_cameras=False)
        doc = api.copy_attribution(
            source_doc["asset"], {**provenance, "apex_previa_lod": lod, "sha256_fonte_apex": source_hash}, dest,
        )
        names = {node.get("name") for node in doc["nodes"]}
        if not transforms.keys() <= names:
            raise ValueError(f"Nós ausentes na exportação: {sorted(transforms.keys() - names)}")
        counted = api.exported_counts(doc)
        total = sum(counted.values())
        if total != sum(counts.values()):
            raise ValueError("O agrupamento ou a exportação descartou triângulos")
        submissions = sum(len(doc["meshes"][node["mesh"]]["primitives"])
                          for node in doc["nodes"] if "mesh" in node)
        levels.append({
            "lod": lod, "arquivo": dest.name, "sha256": api.digest(dest),
            "triangulos": total, "orcamento": budget, "dentro_do_orcamento": total <= budget,
            "desvio_max_caixa_m": max(deviations.values(), default=0.0),
            "desvio_envelope_montado_m": envelope_error,
            "vertices_de_mecanica_limitados_ao_piso_original": restored_clearance,
            "maiores_desvios_por_malha_m": dict(sorted(deviations.items(), key=lambda p: -p[1])[:8]),
            "malhas_com_protecao": protect, "objetos_de_cabine_ocultos": omitted,
            "nos_com_malha": len(counted), "primitivas": submissions, "bytes": dest.stat().st_size,
            "limite_textura_px": _TEXTURE_LIMITS[lod],
        })
        print(f"GT LOD{lod}: {total:,} triângulos, {submissions} primitivas / {budget:,}", flush=True)
        for obj in batched:
            bpy.data.objects.remove(obj, do_unlink=True)
        for data in clones:
            if data.users == 0:
                bpy.data.meshes.remove(data)
    for part, _ in records:
        part.obj.data = part.source
    for data in disposable:
        if data.users == 0:
            bpy.data.meshes.remove(data)
    bpy.data.meshes.remove(empty)
    assert api.digest(source) == source_hash
    summary = {
        "perfil": "rc3", "arquivo_fonte": source.name, "sha256_fonte": source_hash,
        "malhas": len(records), "nos_originais": len(transforms),
        "triangulos_fonte": sum(part.triangles for part, _ in records),
        "amostragem_externa": sample, "niveis": levels,
    }
    (output / "geracao-lods.json").write_text(json.dumps(summary, indent=2, ensure_ascii=False) + "\n")
