"""Preserve and rig the exact R07 flap and central actuator before LOD reduction."""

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
LINK_FACES = range(4976, 4994)
ACTUATOR_FACES = range(4994, 5026)
# In the assembly cross-section the two parent pads are ahead of this
# split; the remaining vertices are the one shared, flap-driven joint.
ACTUATOR_CUT_Z_M = -2.18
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


def _part(source, faces, name, parent, offset, local):
    mesh = _copy_faces(source, sorted(faces), name, offset)
    obj = bpy.data.objects.new(name, mesh)
    for collection in parent.users_collection:
        collection.objects.link(obj)
    obj.parent = parent
    obj.matrix_basis = Matrix.Translation(local)
    return obj


def _actuator_rig(rear, actuator, pivot):
    data = bpy.data.armatures.new("DRS Actuator")
    rig = bpy.data.objects.new("DRS_ActuatorRig", data)
    for collection in rear.users_collection:
        collection.objects.link(rig)
    rig.parent = rear

    view = bpy.context.view_layer
    previous = view.objects.active
    rig.select_set(True)
    view.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    fixed = data.edit_bones.new("DRS_Fixed")
    fixed.head = (0.0, 0.0, 0.0)
    fixed.tail = (0.0, 0.05, 0.0)
    coupler = data.edit_bones.new("DRS_Coupler")
    coupler.head = pivot
    coupler.tail = pivot + Vector((0.0, 0.05, 0.0))
    coupler.parent = fixed
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.select_set(False)
    view.objects.active = previous

    actuator.parent = rig
    fixed_group = actuator.vertex_groups.new(name="DRS_Fixed")
    moving_group = actuator.vertex_groups.new(name="DRS_Coupler")
    fixed_indices = [v.index for v in actuator.data.vertices if v.co.z > ACTUATOR_CUT_Z_M]
    moving_indices = [v.index for v in actuator.data.vertices if v.co.z <= ACTUATOR_CUT_Z_M]
    if not fixed_indices or not moving_indices:
        raise ValueError("O acionador R07 precisa dos apoios fixos e da junta móvel.")
    fixed_group.add(fixed_indices, 1.0, "REPLACE")
    moving_group.add(moving_indices, 1.0, "REPLACE")
    modifier = actuator.modifiers.new(name="DRS · juntas do acionador", type="ARMATURE")
    modifier.object = rig


def extract_drs_flap(rear):
    """Return the original flap, with its independent bellcrank and skinned actuator."""
    if rear.name != "Conjunto traseiro" or rear.type != "MESH":
        raise ValueError("A extração do DRS precisa da malha traseira do Monoposto R07.")
    mesh = rear.data
    if (
        len(mesh.polygons) != REAR_TRIANGLES
        or any(p.loop_total != 3 for p in mesh.polygons)
        or _geometry_fingerprint(mesh) != REAR_FINGERPRINT
    ):
        raise ValueError("As faces da malha traseira divergiram da referência R07.")
    if any(name in bpy.data.objects for name in ("DRS_Flap", "DRS_Linkage", "DRS_Actuator", "DRS_ActuatorRig")):
        raise ValueError("A cena já contém peças do DRS R07.")

    pivot = Vector(HINGE_LOCAL_M)
    zero = Vector((0, 0, 0))
    moving_faces = FLAP_FACES.union(LINK_FACES, ACTUATOR_FACES)
    stationary = [index for index in range(REAR_TRIANGLES) if index not in moving_faces]
    fixed_mesh = _copy_faces(mesh, stationary, mesh.name + " · fixo", zero)
    flap = _part(mesh, FLAP_FACES, "DRS_Flap", rear, pivot, pivot)
    _part(mesh, LINK_FACES, "DRS_Linkage", flap, pivot, zero)
    actuator = _part(mesh, ACTUATOR_FACES, "DRS_Actuator", rear, zero, zero)
    _actuator_rig(rear, actuator, pivot)
    rear.data = fixed_mesh
    if mesh.users == 0:
        bpy.data.meshes.remove(mesh)
    return flap
