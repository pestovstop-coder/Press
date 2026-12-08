# У12 — 3D placeholder assets

Three lightweight, independently exported GLB blockout models for the industrial hard-SF world of «Управление 12». They are made from reusable boxes, tapered faceted hull meshes and low-sided cylinders; there are no interior meshes, texture maps, custom shaders, or engine-dependent effects.

## Contents

- `Ships/ship_civilian_cargo_placeholder.glb` — civilian cargo hauler with three distinct container pods, protected forward command module, twin aft engines and side heat-rejection panels.
- `Ships/ship_border_patrol_placeholder.glb` — shorter, broader armored patrol hull with a protected bridge, sensor mast, paired radar panels, comms dish, service bays and twin engines. No prominent weapon array.
- `Stations/station_border_u12_placeholder.glb` — infrastructure silhouette with central service/operations core, habitation/service blocks, cross truss, two berthing piers, radiator arrays and comms/sensor structures.
- `Previews/` — separate oblique and top orthographic renders for each model, plus `u12_placeholder_models_contact_sheet.png` for quick silhouette comparison.
- `Source/generate_placeholders.py` — procedural source used to build the GLBs and previews. It requires Python 3, `trimesh`, `numpy`, and `Pillow`. Blender was not installed in the creation environment, so `.blend` sources are not included.

## Scale, axes and pivots

- Units are **meters** (Godot's usual 1 unit = 1 meter).
- **+Y is up**.
- Both ships point forward along **−Z**, consistent with the TECH-001 test ship hull's long axis. Ship root/pivot is at local `(0, 0, 0)`, within the main hull near its longitudinal center.
- Station root/pivot is at the center of its central operations core `(0, 0, 0)`; principal docking axis is along Z, radiator span is along X.
- Civilian cargo hull: approximately `11.4 × 7.6 × 36.8 m` (including appendages, excluding nothing); three pods are separately named meshes.
- Patrol craft envelope: approximately `11.4 × 8.2 × 26.8 m`.
- Station envelope: approximately `192 × 55 × 154 m` (X × Y × Z), including radiator/docking projections.

## Godot import

Copy the GLBs into the Godot project (for this repository, `assets/3d/placeholders/Ships/` and `assets/3d/placeholders/Stations/` are appropriate). Godot 4.7.2 imports GLB/glTF 2.0 directly; no plugin is required. Meshes use named PBR materials with base color, metallic and roughness values, and vertex/material colors only—no external textures. Use the GLB root as the scene root or instance it as a `Node3D`; position/rotate the root, not individual mesh parts.

## Godot wrapper scenes

Reusable wrappers live at `scenes/ships/civilian_cargo_placeholder.tscn`, `scenes/ships/border_patrol_placeholder.tscn`, and `scenes/station/border_u12_placeholder.tscn`. They instance these GLBs without adding game logic. The two ship wrappers apply a uniform scale to reach exactly 38 m and 27 m length, and offset the imported child so each ship wrapper origin is at its geometry AABB center. The station wrapper preserves the source operational-core pivot and exact 192 × 154 m X/Z outside envelope. Open `scenes/asset_gallery/placeholder_gallery.tscn` and press F6 to view all three; drag with left mouse to orbit and use the wheel to zoom.

## Validation notes

- GLB files were exported separately and loaded back through trimesh for structural validation.
- Mesh components report closed/watertight surfaces with consistent face winding; no Blender geometry cleanup was available.
- Orthographic previews were software-rendered from the exported mesh geometry on a neutral background. They are not screenshots from Godot.
- Blender and Godot were not installed in the asset-generation environment. Thus `.blend` authoring files and Godot import/runtime verification are not claimed; please validate imports and inspect the GLBs in Godot 4.7.2 on Windows before use.
