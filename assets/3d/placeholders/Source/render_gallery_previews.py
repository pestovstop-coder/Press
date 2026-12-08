#!/usr/bin/env python3
"""Render neutral software preview plates at the Godot wrapper transforms.

These are geometry previews, not screenshots captured from the Godot editor.
Requires the same Python packages as generate_placeholders.py.
"""
from pathlib import Path
import sys
import trimesh

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_placeholders import orthographic_preview

SHIP_CARGO = ROOT / "Ships/ship_civilian_cargo_placeholder.glb"
SHIP_PATROL = ROOT / "Ships/ship_border_patrol_placeholder.glb"
STATION = ROOT / "Stations/station_border_u12_placeholder.glb"
OUT = ROOT / "Previews"


def append_model(target, path, root_position, scale, recenter):
    loaded = trimesh.load(path, force="scene")
    for part_i, (geom_name, source) in enumerate(loaded.geometry.items()):
        mesh = source.copy()
        mesh.apply_scale(scale)
        mesh.apply_translation(tuple(root_position[i] - recenter[i] * scale for i in range(3)))
        target.add_geometry(mesh, geom_name=f"{path.stem}_{geom_name}_{part_i}",
                           node_name=f"{path.stem}_{geom_name}_{part_i}")


def make_gallery(filename, models, title, azimuth, elevation, canvas=(1600, 1000)):
    scene = trimesh.Scene()
    for path, position, scale, center in models:
        append_model(scene, path, position, scale, center)
    orthographic_preview(scene, OUT / filename, title, azimuth=azimuth,
                         elevation=elevation, size=canvas)


if __name__ == "__main__":
    cargo_bounds = ((-5.685, -2.55, -18.0), (5.685, 5.05, 18.8))
    cargo_center = tuple((a + b) * 0.5 for a, b in zip(*cargo_bounds))
    cargo_scale = 38.0 / (cargo_bounds[1][2] - cargo_bounds[0][2])
    patrol_bounds = ((-5.7, -2.488, -12.0), (5.7, 5.7, 14.775))
    patrol_center = tuple((a + b) * 0.5 for a, b in zip(*patrol_bounds))
    patrol_scale = 27.0 / (patrol_bounds[1][2] - patrol_bounds[0][2])
    station_center = (0.0, 0.0, 0.0)  # Keep the authored operational-core pivot.

    gallery = [
        (STATION, (-25.0, 0.0, 0.0), 1.0, station_center),
        (SHIP_CARGO, (110.0, -8.1, 0.0), cargo_scale, cargo_center),
        (SHIP_PATROL, (158.0, -7.875, 0.0), patrol_scale, patrol_center),
    ]
    make_gallery("placeholder_gallery_all_three.png", gallery,
                 "U12 PLACEHOLDER GALLERY  /  1 UNIT = 1 M", 32, 30)
    make_gallery("placeholder_gallery_station_ship_scale.png", gallery,
                 "STATION + SHIPS  /  TRUE RELATIVE SCALE", 18, 34)
    ship_pair = [
        (SHIP_CARGO, (-23.0, 0.0, 0.0), cargo_scale, cargo_center),
        (SHIP_PATROL, (23.0, 0.0, 0.0), patrol_scale, patrol_center),
    ]
    make_gallery("placeholder_gallery_ships_together.png", ship_pair,
                 "CARGO / PATROL  /  38 m vs 27 m", 30, 27, (1300, 850))
    solo = [
        (SHIP_CARGO, (0, 0, 0), cargo_scale, cargo_center),
        (SHIP_PATROL, (0, 0, 0), patrol_scale, patrol_center),
        (STATION, (0, 0, 0), 1.0, station_center),
    ]
    labels = ["CIVILIAN CARGO  /  TARGET LENGTH 38 m",
              "BORDER PATROL  /  TARGET LENGTH 27 m",
              "BORDER STATION U12  /  ENVELOPE 192 × 154 m"]
    names = ["ship_civilian_cargo_integrated.png", "ship_border_patrol_integrated.png",
             "station_border_u12_integrated.png"]
    for model, label, name in zip(solo, labels, names):
        make_gallery(name, [model], label, 34, 27)
