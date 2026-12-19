"""Одноразовый экспорт технического V06 из Blender 5.2. Запуск см. game/README.md."""
from collections import defaultdict
from pathlib import Path
import math
import sys

import bpy
from mathutils import Matrix, Vector


def export(output):
    source = bpy.context
    source.view_layer.update()
    deps = source.evaluated_depsgraph_get()
    objects = bpy.data.objects
    assert bpy.app.version[:2] == (5, 2)
    assert source.scene.unit_settings.scale_length == 1
    assert output.suffix == ".glb" and not output.exists()
    visible = [o for o in source.visible_objects if o.type == "MESH" and not o.hide_render]
    assert len(visible) == 907, "Ожидается исходная видимость V06"
    # В V06 корень V03 и старые Empty не совпадают с видимой сборкой.
    # За начало берём середину пары двигателей в поперечнике, X оставляем.
    engines = [objects[f"Срез  /  сплав | {i:02}"] for i in (1, 2)]
    origin = (engines[0].matrix_world.translation + engines[1].matrix_world.translation) / 2
    origin.x = 0
    # После преобразования glTF Y-up нос смотрит вдоль -Z Godot.
    frame = Matrix.Rotation(-math.pi / 2, 4, 'Z') @ Matrix.Translation(-origin)
    groups = defaultdict(list)
    pivots = {}
    markers = {}
    sections = {"02.1": "Bow", "02.2": "Foredeck", "02.3": "Aftdeck",
                "02.4": "Keel", "02.5": "Seams", "02.6": "Transom",
                "03": "Dorsal", "09": "Lights"}

    def align(name, node):
        pivots[name] = node.matrix_world.normalized()
        return name

    def group(o):
        code = o.users_collection[0].name.split()[0]
        if code in sections:
            return sections[code]
        if code.startswith("07."):
            i = int(code[-1])
            return align(f"Engine_{i}", engines[i - 1])
        if code.startswith("08."):
            pivot = next(a for a in o.users_collection[0].objects if a.name.startswith("Блок ДПО"))
            return align("RCS_" + code[-2:], pivot)
        if code in ("06.1", "06.2"):
            owner = o
            while owner:
                if owner.name.startswith("COVER_"):
                    return align(owner.name, owner)
                if owner.name.startswith("Ячейка | "):
                    return align("Cell_" + owner.name[-2:], owner)
                owner = owner.parent
            return align("Bay", objects["Поддон отсека"])
        raise ValueError(o.name)

    for o in visible:
        groups[group(o)].append(o)

    def deck(name, x, y):
        hit, p, normal, _, part, _ = source.scene.ray_cast(
            deps, Vector((x, y, 22)), Vector((0, 0, -1)))
        assert hit and normal.z > 0.99 and part in visible, name
        markers[name] = p

    for side in ("FWD", "AFT"):
        pockets = [o for o in visible if o.name.startswith("Карман обоймы  /  " + side)]
        assert len(pockets) == 2
        center = (pockets[0].matrix_world.translation + pockets[1].matrix_world.translation) / 2
        deck("SOCKET_" + side, center.x, center.y)
        assert abs(center.z - markers["SOCKET_" + side].z - 0.476) < 0.001
    for name in ("PORT_RADAR", "PORT_COMMS", "PORT_OPT_1", "PORT_OPT_2", "PORT_ANT_1", "PORT_ANT_2"):
        offset = objects[name].matrix_world.translation - objects[name].parent.matrix_world.translation
        deck(name, offset.x, origin.y + offset.y)
    for i, engine in enumerate(engines, 1):
        p = engine.matrix_world.translation
        markers[f"PORT_MAIN_{i}"] = p.copy()
        p.x = max((engine.matrix_world @ Vector(v)).x for v in engine.bound_box)
        markers[f"FX_MAIN_{i}"] = p.copy()

    # Отдельная сцена только в памяти. Не меняем авторские меши и не сохраняем .blend.
    scene = bpy.data.scenes.new("Flight")
    total = 0
    lamp_materials = {}
    batches = {}
    for key, items in groups.items():
        pivot = pivots.get(key, Matrix.Translation(origin))
        batches[key] = []
        for o in items:
            evaluated = o.evaluated_get(deps)
            mesh = bpy.data.meshes.new_from_object(evaluated, depsgraph=deps)
            total += len(mesh.loop_triangles)
            # У булевых срезов встречается пустой второй слот материала.
            for j, mat in enumerate(mesh.materials):
                if not mat:
                    mesh.materials[j] = mesh.materials[0]
                elif mat.name[:2] in ("L1", "L3", "L4"):
                    # HDR-эмиссия исходника выбеливает лампы в GL Compatibility.
                    # Сохраняем их оттенки, меняя лишь копии экспортных материалов.
                    if mat not in lamp_materials:
                        lamp = mat.copy()
                        shader = next(n for n in lamp.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
                        strength = {"L1": 0.82, "L3": 0.58, "L4": 0.23}[mat.name[:2]]
                        shader.inputs["Emission Strength"].default_value = strength
                        base = shader.inputs["Base Color"].default_value
                        shader.inputs["Base Color"].default_value = (*[c * 0.18 for c in base[:3]], 1)
                        lamp_materials[mat] = lamp
                    mesh.materials[j] = lamp_materials[mat]
            mesh.transform(pivot.inverted() @ evaluated.matrix_world)
            copy = bpy.data.objects.new("Part", mesh)
            scene.collection.objects.link(copy)
            batches[key].append(copy)
    assert total == 1039068, total
    source.window.scene = scene
    source.view_layer.update()
    for key, batch in batches.items():
        first = batch[0]
        if len(batch) > 1:
            with source.temp_override(active_object=first, selected_editable_objects=batch):
                assert 'FINISHED' in bpy.ops.object.join()
        # Имена исходных крышек заняты в исходной сцене. Меняем только имена копий.
        first.name = key.replace("COVER_", "Cover_")
        first.data.name = first.name
        first.matrix_world = frame @ pivots.get(key, Matrix.Translation(origin))
    for name, pos in markers.items():
        marker = bpy.data.objects.new(name.replace("SOCKET_", "Socket_").replace("PORT_", "Port_"), None)
        scene.collection.objects.link(marker)
        marker.location = frame @ pos
    source.view_layer.update()
    assert sum(len(o.data.loop_triangles) for o in scene.objects if o.type == 'MESH') == total
    print("V06:", len(visible), "->", len(batches), "groups,", total, "triangles", len(markers), "markers")
    assert 'FINISHED' in bpy.ops.export_scene.gltf(
        filepath=str(output), export_format='GLB', use_active_scene=True,
        export_yup=True, export_animations=False, export_lights=False, export_cameras=False,
        export_texcoords=False, export_tangents=False, export_skins=False,
        export_morph=False, export_attributes=False, export_normals=True)


if __name__ == "__main__":
    export(Path(sys.argv[sys.argv.index("--") + 1]).resolve())
