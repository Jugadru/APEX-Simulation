"""Isolate the authored upper flap from the exact R07 mesh before LOD reduction."""

from hashlib import sha256
import struct

import bpy
from mathutils import Matrix, Vector


# Polygon indices after the Blender 4.5 glTF importer, across all three
# materials used by the original component. The source order is fingerprinted.
FLAP_FACES = frozenset(
    index for first, stop in ((3337, 3362), (4795, 4835), (4923, 4976), (5034, 5058))
    for index in range(first, stop)
)
REAR_FINGERPRINT = "c05ddef42c6159ec614f7c3df58ca6169862c2be46d2cc333545a50e4f152856"
REAR_TRIANGLES = 5620
# Midpoint of the two original hexagonal hinge pins, in rear-mesh coordinates.
HINGE_LOCAL_M = (0.0, 0.9877158999443054, -2.254769722620646)


def _geometry_fingerprint(mesh):
    fingerprint = sha256()
    for polygon in mesh.polygons:
        for index in polygon.vertices:
            fingerprint.update(struct.pack("<3f", *mesh.vertices[index].co))
    return fingerprint.hexdigest()


def _copy_faces(source, indices, name, offset):
    source_faces = [source.polygons[index] for index in indices]
    vertex_map = {}
    vertices = []
    triangles = []
    for face in source_faces:
        triangle = []
        for index in face.vertices:
            if index not in vertex_map:
                vertex_map[index] = len(vertices)
                vertices.append(source.vertices[index].co - offset)
            triangle.append(vertex_map[index])
        triangles.append(triangle)

    target = bpy.data.meshes.new(name)
    target.from_pydata(vertices, [], triangles)
    for material in source.materials:
        target.materials.append(material)
    uv_layers = [(uv, target.uv_layers.new(name=uv.name)) for uv in source.uv_layers]
    for src, dst in uv_layers:
        dst.active_render = src.active_render
    if uv_layers:
        target.uv_layers.active_index = source.uv_layers.active_index

    normals = []
    for src_face, dst_face in zip(source_faces, target.polygons, strict=True):
        dst_face.material_index = src_face.material_index
        dst_face.use_smooth = src_face.use_smooth
        for src_index, dst_index in zip(src_face.loop_indices, dst_face.loop_indices, strict=True):
            for src_uv, dst_uv in uv_layers:
                dst_uv.data[dst_index].uv = src_uv.data[src_index].uv
            if source.has_custom_normals:
                normals.append(source.corner_normals[src_index].vector)
    if normals:
        target.normals_split_custom_set(normals)
    target.update()
    return target


def extract_drs_flap(rear):
    """Split the R07 rear mesh and return its pivot-centered, renderable flap."""
    if rear.name != "Conjunto traseiro" or rear.type != "MESH":
        raise ValueError("A extração do DRS precisa da malha traseira do Monoposto R07.")
    mesh = rear.data
    if (
        len(mesh.polygons) != REAR_TRIANGLES
        or any(p.loop_total != 3 for p in mesh.polygons)
        or _geometry_fingerprint(mesh) != REAR_FINGERPRINT
    ):
        raise ValueError("As faces da malha traseira divergiram da referência R07.")
    if bpy.data.objects.get("DRS_Flap") is not None:
        raise ValueError("A cena já contém um nó DRS_Flap.")

    pivot = Vector(HINGE_LOCAL_M)
    stationary = [index for index in range(REAR_TRIANGLES) if index not in FLAP_FACES]
    fixed_mesh = _copy_faces(mesh, stationary, mesh.name + " · fixo", Vector((0, 0, 0)))
    flap_mesh = _copy_faces(mesh, sorted(FLAP_FACES), "DRS_Flap", pivot)
    flap = bpy.data.objects.new("DRS_Flap", flap_mesh)
    for collection in rear.users_collection:
        collection.objects.link(flap)
    flap.parent = rear
    flap.matrix_basis = Matrix.Translation(pivot)
    rear.data = fixed_mesh
    if mesh.users == 0:
        bpy.data.meshes.remove(mesh)
    return flap
