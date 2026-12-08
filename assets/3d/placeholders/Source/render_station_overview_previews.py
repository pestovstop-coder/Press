#!/usr/bin/env python3
"""Offline geometry preview plates for STATION-VIEW-001.

These are NOT screenshots from the Godot runtime/editor. They provide useful
static views when Godot cannot be launched in the asset build environment.
Requires trimesh, numpy and Pillow.
"""
from pathlib import Path
import random
import sys
import trimesh
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
PREVIEW_DIR = ROOT / "Previews"
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_placeholders import add_box, orthographic_preview

STATION = ROOT / "Stations/station_border_u12_placeholder.glb"


def load_station():
    source = trimesh.load(STATION, force="scene")
    result = trimesh.Scene()
    for node in source.graph.nodes_geometry:
        transform, geometry_name = source.graph[node]
        mesh = source.geometry[geometry_name].copy()
        mesh.apply_transform(transform)
        result.add_geometry(mesh, geom_name=geometry_name, node_name=node)
    return result


def add_arrival_ship(scene):
    # The same simple visual language and approximate scale as the demo ship.
    add_box(scene, "ArrivalHull", (0, 42, 470), (2.8, 1.2, 5.0), "pale")
    add_box(scene, "ArrivalCockpit", (0, 42.55, 468.55), (1.25, 0.55, 1.0), "blue")


def add_world_space_stars(image, seed, title):
    image = image.convert("RGB")
    pixels = image.load()
    bg = (233, 236, 238)
    width, height = image.size
    rng = random.Random(seed)
    for y in range(height):
        for x in range(width):
            if pixels[x, y] == bg:
                pixels[x, y] = (3, 7, 18)
    draw = ImageDraw.Draw(image)
    for _ in range(430):
        x = rng.randrange(10, width - 10)
        y = rng.randrange(10, height - 10)
        if pixels[x, y] == (3, 7, 18):
            luminance = rng.choice((105, 130, 160, 190, 225))
            draw.point((x, y), fill=(luminance - 8, luminance, 255))
    try:
        from PIL import ImageFont
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 29)
        small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 18)
    except OSError:
        font = ImageFont.load_default()
        small = font
    draw.rectangle((0, 0, width, 105), fill=(3, 7, 18))
    draw.rectangle((width - 285, height - 55, width, height), fill=(3, 7, 18))
    draw.text((36, 26), title, fill=(227, 234, 245), font=font)
    draw.text((38, 65), "У12  /  ОБЪЁМНАЯ СТАНЦИЯ  /  МЕТРЫ",
              fill=(148, 171, 197), font=small)
    draw.text((width - 250, height - 42), "WORLD-SPACE PREVIEW",
              fill=(148, 171, 197), font=small)
    return image


def render(name, title, azimuth, elevation, include_ship=False, close=False):
    scene = load_station()
    if include_ship:
        add_arrival_ship(scene)
    if close:
        center = (scene.bounds[0] + scene.bounds[1]) * 0.5
        zoom_scene = trimesh.Scene()
        for node in list(scene.graph.nodes_geometry):
            transform, geometry_name = scene.graph[node]
            mesh = scene.geometry[geometry_name].copy()
            mesh.apply_transform(transform)
            mesh.apply_translation(-center)
            mesh.apply_scale(2.3)
            zoom_scene.add_geometry(mesh, geom_name=geometry_name, node_name=node)
        scene = zoom_scene
    image_path = PREVIEW_DIR / name
    image = orthographic_preview(
        scene, image_path, title, azimuth=azimuth, elevation=elevation,
        size=(1600, 1000), zoom=2.1 if close else 1.0, vertical_center=0.53
    )
    seed = sum((index + 1) * byte for index, byte in enumerate(name.encode("utf-8")))
    add_world_space_stars(image, seed, title).save(image_path)


if __name__ == "__main__":
    views = [
        ("station_view_001_initial.png", "U12 / INITIAL 3-4 VIEW", 32, 32, False, False),
        ("station_view_001_top.png", "U12 / TOP VIEW", 30, 82, False, False),
        ("station_view_001_side.png", "U12 / SIDE VIEW", 90, 5, False, False),
        ("station_view_001_bottom.png", "U12 / LOWER ORBIT VIEW", 35, -72, False, False),
        ("station_view_001_close.png", "U12 / CLOSE GEOMETRY VIEW", 35, 28, False, True),
        ("station_view_001_arrival.png", "U12 / ARRIVAL APPROACH PREVIEW", 32, 32, True, False),
    ]
    for args in views:
        render(*args)
