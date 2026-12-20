"""Экспорт сборки Rubezh_002. Исходная сцена не сохраняется. См. game/assets/README.md."""
from collections import defaultdict
from pathlib import Path
import math
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector


def export(output):
    ctx = bpy.context
    assert bpy.app.version[:2] == (5, 2) and ctx.scene.unit_settings.scale_length == 1
    assert output.suffix == ".glb" and not output.exists()
    ctx.scene.frame_set(1)
    deps = ctx.evaluated_depsgraph_get()
    visible = [o for o in ctx.visible_objects if o.type == "MESH" and not o.hide_render]
    assert len(visible) == 273, "Проверьте состав и видимость Rubezh_002"
    # Blender (-X вперёд, Z вверх) -> glTF/Godot (-Z вперёд, Y вверх).
    frame = Matrix.Rotation(-math.pi / 2, 4, 'Z')
    scene = bpy.data.scenes.new("Flight")
    groups = defaultdict(list)
    poses = {}
    parents = {}
    markers = {}
    stats = defaultdict(int)
    objects = ctx.scene.objects

    def add(name, mesh, world, pivot, parent=None):
        poses[name] = pivot
        parents[name] = parent
        # Масштаб запекается в копии. Оси вращения остаются ортонормальными.
        transform = pivot.inverted() @ world
        assert transform.determinant() > 0
        if mesh.has_custom_normals:
            normal_matrix = transform.to_3x3().inverted().transposed()
            normals = [(normal_matrix @ n.vector).normalized() for n in mesh.corner_normals]
            mesh.transform(transform)
            mesh.normals_split_custom_set(normals)
        else:
            mesh.transform(transform)
        part = bpy.data.objects.new("Part", mesh)
        scene.collection.objects.link(part)
        groups[name].append(part)

    def evaluated(o):
        mesh = bpy.data.meshes.new_from_object(o.evaluated_get(deps), depsgraph=deps)
        stats[o.users_collection[0].name] += len(mesh.loop_triangles)
        return mesh

    # Семь пар зеркальных блоков. В исходнике одна кормовая пара создана справа.
    zones = ("TopFore", "SideFore", "SideAft", "TopAft", "BottomFore", "BottomAft", "Bow")
    for o in visible:
        mesh = evaluated(o)
        world = o.matrix_world.copy()
        if o.name.startswith(("Сопло ДПО", "Горловина ниши")):
            nozzle = o.name.startswith("Сопло")
            index = int(o.name.partition(".")[2] or 0)
            zone = zones[index // 2 if nozzle else index]
            assert o.modifiers[0].mirror_object.name == "Рубеж"
            for side, sign in (("L", -1), ("R", 1)):
                piece = mesh.copy()
                bm = bmesh.new()
                bm.from_mesh(piece)
                remove = [v for v in bm.verts if (world @ v.co).y * sign < 0]
                assert len(remove) * 2 == len(bm.verts)
                bmesh.ops.delete(bm, geom=remove, context='VERTS')
                bm.to_mesh(piece)
                bm.free()
                # Отражаем центр и ось, не оставляя отрицательного масштаба.
                center = world.translation.copy()
                axis = world.to_3x3().col[2].normalized()
                if center.y * sign < 0:
                    center.y *= -1
                    axis.y *= -1
                pivot = axis.to_track_quat('Z', 'Y').to_matrix().to_4x4()
                pivot.translation = center
                block = f"RCS_{zone}_{side}"
                if nozzle:
                    key = f"{block}_{index % 2 + 1}"
                    rim = max(((world @ v.co) - center).dot(axis) for v in piece.vertices)
                    markers["FX_" + key] = (key, pivot @ Matrix.Translation((0, 0, rim)))
                    add(key, piece, world, pivot, block)
                else:
                    add(block, piece, world, pivot)
        elif o.name.startswith("T01_"):
            def turret_name(part):
                return part.name.removesuffix(".002").replace(".", "_")
            parent = turret_name(o.parent) if o.parent else "Socket_FWD"
            add(turret_name(o), mesh, world, world.normalized(), parent)
        elif o.name.startswith("Посадочное кольцо"):
            add("Socket_FWD", mesh, world, world.normalized())
        elif o.name == "Рубеж":
            add("Hull", mesh, world, frame.inverted())
        elif o.parent and o.parent.name.startswith("МД "):
            # Старые Empty указывают на другую сборку. Берём реальные срезы.
            number = int(o.parent.name.split()[1])
            rim = objects[f"Срез  /  сплав | {number:02}"]
            pivot = rim.matrix_world.normalized()
            key = f"Engine_{number}"
            if o == rim:
                z = max((pivot.inverted() @ world @ v.co).z for v in mesh.vertices)
                markers[f"FX_MAIN_{number}"] = (key, pivot @ Matrix.Translation((0, 0, z)))
            add(key, mesh, world, pivot)
        else:
            assert o.users_collection[0].name == "Торпедный отсек"
            owner = o
            while owner.parent and not owner.name.startswith(("COVER_", "Ячейка |")):
                owner = owner.parent
            if owner.name.startswith(("COVER_", "Ячейка |")):
                prefix = "Cover_" if owner.name.startswith("COVER_") else "Cell_"
                add(prefix + owner.name.split(".")[0][-2:], mesh, world,
                    owner.matrix_world.normalized(), "Bay")
            else:
                add("Bay", mesh, world, objects["Поддон отсека.002"].matrix_world.normalized())

    ctx.window.scene = scene
    ctx.view_layer.update()
    nodes = {}
    for key, batch in groups.items():
        first = batch[0]
        if len(batch) > 1:
            with ctx.temp_override(active_object=first, selected_editable_objects=batch):
                assert 'FINISHED' in bpy.ops.object.join()
        nodes[key] = first
        first.data.name = key
    for key, (parent, pose) in markers.items():
        poses[key] = pose
        parents[key] = parent
        nodes[key] = bpy.data.objects.new(key, None)
        scene.collection.objects.link(nodes[key])
    for key, node in nodes.items():
        node.name = key
        assert node.name == key, node.name
        parent = parents[key]
        if parent:
            node.parent = nodes[parent]
            node.matrix_basis = poses[parent].inverted() @ poses[key]
        else:
            node.matrix_basis = frame @ poses[key]
    ctx.view_layer.update()
    total = sum(len(o.data.loop_triangles) for o in scene.objects if o.type == "MESH")
    assert total == sum(stats.values()) and len(markers) == 30
    print(dict(stats), total, "triangles", len(groups), "meshes")
    assert 'FINISHED' in bpy.ops.export_scene.gltf(
        filepath=str(output), export_format='GLB', use_active_scene=True,
        export_yup=True, export_animations=False, export_lights=False, export_cameras=False,
        export_texcoords=False, export_tangents=False, export_skins=False,
        export_morph=False, export_attributes=False, export_normals=True)


if __name__ == "__main__":
    export(Path(sys.argv[sys.argv.index("--") + 1]).resolve())
