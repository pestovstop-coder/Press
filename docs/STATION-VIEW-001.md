# STATION-VIEW-001 — U12 station overview

## Findings / cause

`scenes/station/station.tscn` was not a standalone visual station scene: it contained only the procedural `StationView` script, whose `_ready()` asserts that a `GridState` has been injected by `prototype_controller.gd`. Running that scene directly therefore violates its required setup. Meanwhile the project main scene instantiated the small placement-grid prototype (12 × 8 cells at 2 m each), not the imported U12 station GLB. This explains the scene/content mismatch; an actual Godot startup failure was not captured because the engine executable could not be obtained in this environment.

The current startup scene now presents the imported station GLB directly, centered on its measured geometry bounds. The previous construction panel is no longer the main screen; the existing grid/controller and placement code are left intact and unused by the overview.

## Current scene / camera

- Startup: `scenes/main/main.tscn` → `scripts/main/station_overview.gd`.
- Model: `assets/3d/placeholders/Stations/station_border_u12_placeholder.glb`.
- Source AABB: X 192 m, Y 55.25 m, Z 154 m; geometric center Y = 15.625 m relative to the authored core pivot.
- Camera: perspective, FOV 38°, near 0.1 m, far 2700 m; initial distance 610 m, yaw 32°, elevation 32°, centered on the measured geometric center.
- Orbit: right mouse drag, full 360° yaw; elevation limits −78°…+84°.
- Zoom: wheel, 24…1050 m. Camera movement is clipped against runtime concave collision generated from the imported station mesh, with 7 m clearance.
- Pan: middle mouse drag, clamped to 110 m from the initial center. Home resets camera position, zoom and angles.
- Background: 420 deterministic MultiMesh sphere stars placed as world-space 3D points at 1260…1480 m, so their screen positions change with camera rotation. No nebula or screen-locked star image.
- Lighting: two directional lights plus environment ambient light.

## Arrival demonstration

`Показать прибытие корабля` spawns the existing simple visual test ship at `(0, 42, 470)`, points its forward axis toward the route endpoint `(0, -2, 112)`, and eases through an elevated midpoint over 12 seconds. It hides only after reaching the endpoint and reports completion; pressing the button again restarts the route. This is a presentation path, not flight simulation.

## Previews / validation status

`assets/3d/placeholders/Previews/station_view_001_*.png` contains six static offline geometry previews: initial, top, side, bottom, close geometry, and arrival approach. They are software-rendered from the GLB, not screenshots captured from Godot and cannot validate input, collision response, lighting/rendering, or actual import behavior.

Static inspection confirms the station GLB path exists and has the documented bounds. GDScript formatting and lint passed; `git diff --check` passed. I attempted to obtain Godot 4.7.2 from the official GitHub release, but the download redirect failed at the network connection. Thus Godot 4.7.2 GL Compatibility import, startup rendering, all mouse/key controls, star motion, camera collision, and the arrival button have **not** been runtime-tested. The report must not be read as claiming those tests passed.
