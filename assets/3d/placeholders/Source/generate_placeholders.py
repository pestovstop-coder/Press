#!/usr/bin/env python3
"""Procedural source for the U12 placeholder GLB models and orthographic previews.

Requires Python 3, trimesh, numpy and Pillow. Units are meters; +Y is up and
ship bows point toward -Z, matching the TECH-001 test ship's long axis.
"""
from pathlib import Path
import math
import numpy as np
import trimesh
from trimesh.visual.material import PBRMaterial
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SHIP_DIR = ROOT / "Ships"
STATION_DIR = ROOT / "Stations"
PREVIEW_DIR = ROOT / "Previews"
for folder in (SHIP_DIR, STATION_DIR, PREVIEW_DIR):
    folder.mkdir(parents=True, exist_ok=True)

MATERIALS = {
    "graphite": ((65, 75, 84, 255), 0.72, 0.28),
    "steel": ((125, 137, 145, 255), 0.78, 0.24),
    "pale": ((174, 180, 180, 255), 0.65, 0.18),
    "dark": ((38, 46, 53, 255), 0.55, 0.35),
    "blue": ((66, 111, 130, 255), 0.5, 0.2),
    "amber": ((185, 132, 55, 255), 0.35, 0.12),
    "white": ((207, 211, 205, 255), 0.4, 0.16),
}


def mat(name):
    color, metallic, roughness = MATERIALS[name]
    return PBRMaterial(name=name, baseColorFactor=color, metallicFactor=metallic,
                       roughnessFactor=roughness, doubleSided=False)


def add_box(scene, name, center, size, material="steel", chamfer=0.0):
    mesh = trimesh.creation.box(extents=size)
    mesh.apply_translation(center)
    mesh.visual.material = mat(material)
    scene.add_geometry(mesh, geom_name=name, node_name=name)
    return mesh


def add_cylinder(scene, name, center, radius, height, material="dark", axis="z", sections=12):
    mesh = trimesh.creation.cylinder(radius=radius, height=height, sections=sections)
    if axis == "x":
        mesh.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2, [0, 1, 0]))
    elif axis == "y":
        mesh.apply_transform(trimesh.transformations.rotation_matrix(math.pi / 2, [1, 0, 0]))
    mesh.apply_translation(center)
    mesh.visual.material = mat(material)
    scene.add_geometry(mesh, geom_name=name, node_name=name)
    return mesh


def add_wedge(scene, name, stations, material="graphite"):
    # Each longitudinal station is (z, half-width, lower-y, upper-y), with
    # clipped corners for a visibly faceted, manufactured pressure hull.
    ring = [(-0.74, -0.44), (0.74, -0.44), (1.0, -0.18), (1.0, 0.2),
            (0.68, 0.5), (-0.68, 0.5), (-1.0, 0.2), (-1.0, -0.18)]
    vertices = []
    for z, halfw, low, high in stations:
        for x_factor, y_factor in ring:
            y = (low + high) * 0.5 + y_factor * (high - low)
            vertices.append((x_factor * halfw, y, z))
    faces = []
    count = len(ring)
    for s in range(len(stations) - 1):
        for i in range(count):
            a = s * count + i
            b = s * count + (i + 1) % count
            c = (s + 1) * count + (i + 1) % count
            d = (s + 1) * count + i
            faces.extend(((a, b, c), (a, c, d)))
    # Fan-triangulate end caps so the mesh uses uniform triangular faces.
    for i in range(1, count - 1):
        faces.append((0, i + 1, i))
        cap = (len(stations) - 1) * count
        faces.append((cap, cap + i, cap + i + 1))
    mesh = trimesh.Trimesh(vertices=np.asarray(vertices), faces=np.asarray(faces), process=True)
    mesh.visual.material = mat(material)
    scene.add_geometry(mesh, geom_name=name, node_name=name)
    return mesh


def cargo_ship():
    scene = trimesh.Scene(base_frame="ship_civilian_cargo_placeholder")
    add_wedge(scene, "PressureHull", [(-18, 0.35, -1.0, 0.4), (-14, 2.4, -2.2, 2.0),
        (-7, 3.7, -2.6, 2.3), (6, 4.4, -2.7, 2.4), (13, 3.4, -2.4, 2.2),
        (17, 2.2, -2.0, 1.9), (18, 1.5, -1.7, 1.7)], "graphite")
    # Fore command capsule and forward windows, deliberately small and protected.
    add_box(scene, "CommandModule", (0, 2.15, -12.5), (3.2, 1.5, 4.2), "pale")
    add_box(scene, "BridgeGlazing", (0, 2.94, -13.0), (2.3, 0.12, 1.5), "blue")
    # Three independent standardized cargo pods, visibly separate from the hull.
    for i, z in enumerate((-5.0, 2.0, 9.0), 1):
        add_box(scene, f"CargoPod_{i}", (0, 3.45, z), (6.5, 3.0, 5.7), "steel" if i != 2 else "pale")
        add_box(scene, f"CargoPodBand_{i}", (0, 3.45, z - 2.90), (6.58, 2.45, 0.18), "amber")
        for x in (-2.55, 2.55):
            add_box(scene, f"PodLatch_{i}_{x}", (x, 3.5, z), (0.22, 3.1, 5.9), "dark")
    # Aft propulsion blocks and modest radiator/heat-rejection panels.
    for x in (-2.1, 2.1):
        add_box(scene, f"EnginePod_{x}", (x, -0.3, 16.6), (1.7, 2.0, 3.5), "dark")
        add_cylinder(scene, f"Nozzle_{x}", (x, -0.3, 18.55), 0.65, 0.5, "steel", sections=10)
        add_box(scene, f"RadiatorRoot_{x}", (x * 1.9, -1.0, 5.0), (0.45, 0.25, 7.0), "dark")
        add_box(scene, f"RadiatorPanel_{x}", (x * 2.35, -1.1, 5.0), (1.5, 0.16, 8.0), "blue")
    # Topside docking collar and service lines.
    add_cylinder(scene, "DockingCollar", (0, 2.5, -8.0), 1.0, 0.8, "amber", axis="y")
    add_box(scene, "ServiceTrunk", (0, -2.2, 0.0), (1.2, 0.7, 13.0), "pale")
    return scene


def patrol_ship():
    scene = trimesh.Scene(base_frame="ship_border_patrol_placeholder")
    add_wedge(scene, "ArmoredHull", [(-12.0, 0.6, -1.3, 0.6), (-9.5, 3.1, -2.2, 1.9),
        (-4.0, 5.0, -2.8, 2.4), (4.0, 5.4, -2.8, 2.6), (9.5, 4.2, -2.5, 2.2),
        (12.5, 2.8, -2.2, 2.0), (13.5, 2.0, -1.8, 1.7)], "graphite")
    # Layered armor plates convey robustness without turning into a fighter.
    for x in (-3.4, 3.4):
        add_box(scene, f"ShoulderArmor_{x}", (x, 1.35, 0.0), (2.2, 1.0, 9.2), "steel")
        add_box(scene, f"SideServiceBay_{x}", (x * 1.23, -0.8, 3.2), (1.5, 1.25, 4.5), "pale")
        add_box(scene, f"HeatPanel_{x}", (x * 1.5, -1.4, 1.0), (1.2, 0.18, 6.5), "blue")
        add_box(scene, f"EngineHousing_{x}", (x * 0.55, -0.1, 12.7), (2.3, 2.4, 3.3), "dark")
        add_cylinder(scene, f"EngineNozzle_{x}", (x * 0.55, -0.1, 14.5), 0.86, 0.55, "steel", sections=12)
    # Protected command blister on the bow.
    add_box(scene, "BridgeArmor", (0, 2.28, -7.3), (3.4, 1.2, 3.2), "pale")
    add_box(scene, "BridgeWindow", (0, 2.9, -8.0), (1.8, 0.12, 1.1), "blue")
    # Distinct sensor mast, paired radar panels and communications dish.
    add_box(scene, "SensorMast", (0, 4.2, -1.2), (0.42, 3.0, 0.42), "steel")
    add_box(scene, "RadarPanel_Port", (-1.0, 5.15, -1.2), (1.5, 0.22, 0.8), "amber")
    add_box(scene, "RadarPanel_Starboard", (1.0, 5.15, -1.2), (1.5, 0.22, 0.8), "amber")
    add_cylinder(scene, "CommsDishStem", (0, 4.2, -4.8), 0.14, 2.0, "steel", axis="y", sections=8)
    add_cylinder(scene, "CommsDish", (0, 5.25, -4.8), 0.9, 0.22, "pale", axis="y", sections=12)
    add_box(scene, "AftServiceModule", (0, -1.35, 7.5), (3.0, 1.1, 4.0), "steel")
    return scene


def border_station():
    scene = trimesh.Scene(base_frame="station_border_u12_placeholder")
    # Central service core with cross trusses: broad infrastructure silhouette.
    add_box(scene, "CentralOperationsCore", (0, 0, 0), (22, 14, 22), "graphite")
    add_box(scene, "ControlDeck", (0, 7.7, -1), (14, 2.0, 12), "pale")
    add_box(scene, "VerticalServiceSpine", (0, 0, 0), (8, 9, 112), "steel")
    add_box(scene, "CrossTruss", (0, 0, 0), (156, 7, 8), "dark")
    # Modular habitation / administration blocks, distinct and connected.
    for x, z in ((-23, 0), (23, 0), (0, -24), (0, 24)):
        add_box(scene, f"HabitationBlock_{x}_{z}", (x, 0, z), (19, 12, 18), "pale")
        add_box(scene, f"WindowStrip_{x}_{z}", (x, 6.2, z), (12, 0.25, 0.5), "blue")
        add_box(scene, f"Connector_{x}_{z}", (x * 0.58, 0, z * 0.58), (10, 6, 10), "steel")
    # Two opposed docking piers and visible berthing collars.
    for side in (-1, 1):
        z = side * 61
        add_box(scene, f"DockPier_{side}", (0, -2, z), (18, 10, 32), "steel")
        add_box(scene, f"BerthDeck_{side}", (0, -7.4, z), (28, 1.0, 24), "pale")
        for x in (-10, 10):
            add_box(scene, f"MooringArm_{side}_{x}", (x, -1, z), (3, 12, 27), "dark")
            add_cylinder(scene, f"DockingRing_{side}_{x}", (x, 5.4, z), 2.5, 0.8, "amber", axis="y", sections=16)
    # Heat-rejection arrays on the transverse ends, not aerodynamic wings.
    for side in (-1, 1):
        x = side * 76
        add_box(scene, f"RadiatorBoom_{side}", (side * 51, -1, 0), (52, 4, 5), "steel")
        for z in (-13, 13):
            add_box(scene, f"RadiatorPanel_{side}_{z}", (x, -4.0, z), (40, 0.8, 15), "blue")
            for rib in (-16, -8, 0, 8, 16):
                add_box(scene, f"RadiatorRib_{side}_{z}_{rib}", (x + rib, -3.45, z), (0.35, 0.35, 15.5), "pale")
    # Prominent but restrained communications and sensor structures.
    add_box(scene, "CommsTower", (0, 21, 0), (4, 26, 4), "steel")
    add_cylinder(scene, "SensorDishStem", (0, 36, -5), 0.45, 6.0, "dark", axis="y", sections=10)
    add_cylinder(scene, "SensorDish", (0, 40, -5), 5.2, 0.9, "pale", axis="y", sections=20)
    add_box(scene, "DishFeed", (0, 42, -5), (1.2, 2.5, 1.2), "amber")
    add_box(scene, "BeaconMast", (0, 18, 14), (1.2, 16, 1.2), "dark")
    add_box(scene, "BeaconHousing", (0, 27, 14), (4, 2.0, 4), "amber")
    # Redundant small service and power modules at the base of the spine.
    for x in (-12, 12):
        add_box(scene, f"PowerModule_{x}", (x, -9.5, 0), (8, 5, 14), "dark")
        add_box(scene, f"ServiceModule_{x}", (x, -1, -14), (8, 7, 8), "pale")
    return scene


def export(scene, folder, filename):
    path = folder / filename
    path.write_bytes(scene.export(file_type="glb"))
    return path


def orthographic_preview(scene, path, title, azimuth=38, elevation=26, size=(1200, 760), zoom=1.0, vertical_center=0.57):
    vertex_parts, face_parts, color_parts = [], [], []
    vertex_offset = 0
    for mesh_part in scene.geometry.values():
        part_vertices = np.asarray(mesh_part.vertices)
        part_faces = np.asarray(mesh_part.faces) + vertex_offset
        material_name = getattr(mesh_part.visual.material, "name", "steel")
        rgba = MATERIALS.get(material_name, MATERIALS["steel"])[0]
        vertex_parts.append(part_vertices)
        face_parts.append(part_faces)
        color_parts.append(np.tile(np.asarray(rgba, dtype=np.uint8), (len(part_faces), 1)))
        vertex_offset += len(part_vertices)
    vertices = np.vstack(vertex_parts)
    faces = np.vstack(face_parts)
    face_colors = np.vstack(color_parts)
    center = (vertices.min(axis=0) + vertices.max(axis=0)) * 0.5
    points = vertices - center
    az, el = math.radians(azimuth), math.radians(elevation)
    right = np.array([math.cos(az), 0, -math.sin(az)])
    up = np.array([-math.sin(el) * math.sin(az), math.cos(el), -math.sin(el) * math.cos(az)])
    depth = np.array([math.cos(el) * math.sin(az), math.sin(el), math.cos(el) * math.cos(az)])
    projected = np.column_stack((points @ right, points @ up, points @ depth))
    margin_x, margin_y = 90, 100
    scale = min((size[0] - 2 * margin_x) / max(np.ptp(projected[:, 0]), 1e-6),
                (size[1] - 2 * margin_y) / max(np.ptp(projected[:, 1]), 1e-6)) * zoom
    canvas = Image.new("RGB", size, (233, 236, 238))
    draw = ImageDraw.Draw(canvas)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 29)
        small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 18)
    except OSError:
        font = ImageFont.load_default(); small = font
    draw.text((36, 26), title, fill=(38, 48, 56), font=font)
    draw.text((38, 65), "U12  /  HARD-SF INDUSTRIAL BLOCKOUT  /  METERS", fill=(75, 91, 99), font=small)
    xy = np.column_stack((size[0] * 0.5 + projected[:, 0] * scale,
                          size[1] * vertical_center - projected[:, 1] * scale))
    light = np.array([-0.42, 0.78, -0.46]); light /= np.linalg.norm(light)
    order = np.argsort(projected[faces, 2].mean(axis=1))
    for face_index in order:
        face = faces[face_index]
        normal = np.cross(points[face[1]] - points[face[0]], points[face[2]] - points[face[0]])
        length = np.linalg.norm(normal)
        if length < 1e-9: continue
        normal /= length
        if np.dot(normal, depth) <= 0: continue
        lambert = max(0.0, float(np.dot(normal, light)))
        shade = 0.72 + 0.28 * lambert
        color = tuple(int(max(0, min(255, c * shade))) for c in face_colors[face_index][:3])
        polygon = [(int(xy[i, 0]), int(xy[i, 1])) for i in face]
        draw.polygon(polygon, fill=color, outline=(52, 62, 68))
    view_label = "TOP VIEW" if elevation >= 70 else "TOP + OBLIQUE"
    draw.text((size[0]-250, size[1]-42), view_label, fill=(75, 91, 99), font=small)
    canvas.save(path)
    return canvas


def main():
    models = [
        (cargo_ship(), SHIP_DIR, "ship_civilian_cargo_placeholder.glb", "CIVILIAN CARGO  /  38 m"),
        (patrol_ship(), SHIP_DIR, "ship_border_patrol_placeholder.glb", "BORDER PATROL  /  27 m"),
        (border_station(), STATION_DIR, "station_border_u12_placeholder.glb", "U12 BORDER STATION  /  192 × 154 m ENVELOPE"),
    ]
    rendered = []
    for index, (scene, folder, filename, title) in enumerate(models):
        path = export(scene, folder, filename)
        image_path = PREVIEW_DIR / f"{path.stem}.png"
        image = orthographic_preview(scene, image_path, title, azimuth=34 if index != 2 else 32,
                                     elevation=24 if index != 2 else 30)
        orthographic_preview(scene, PREVIEW_DIR / f"{path.stem}_top.png", title,
                             azimuth=32, elevation=84)
        rendered.append((image, title))
        print(f"Wrote {path} ({path.stat().st_size} bytes), {image_path}")
    # Contact sheet for silhouette comparison, each model shown at the same scale/lighting style.
    sheet = Image.new("RGB", (1800, 560), (224, 229, 232))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 23)
    except OSError:
        font = ImageFont.load_default()
    for i, (image, title) in enumerate(rendered):
        thumb = image.resize((580, 380), Image.Resampling.LANCZOS)
        sheet.paste(thumb, (20 + i * 600, 15))
        d.text((32 + i * 600, 410), title, fill=(35, 46, 54), font=font)
    sheet.save(PREVIEW_DIR / "u12_placeholder_models_contact_sheet.png")


if __name__ == "__main__":
    main()
