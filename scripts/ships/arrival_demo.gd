class_name ArrivalDemo
extends Node3D

signal completed

@export var duration := 12.0
var _tween: Tween


func play(route_start: Vector3, dock_position: Vector3) -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	position = route_start
	look_at(dock_position, Vector3.UP)
	visible = true
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var flyby_midpoint := (route_start + dock_position) * 0.5 + Vector3(0, 8, -3)
	_tween.tween_property(self, "position", flyby_midpoint, duration * 0.58)
	_tween.tween_property(self, "position", dock_position, duration * 0.42)
	_tween.finished.connect(_finish_arrival)


func _finish_arrival() -> void:
	visible = false
	completed.emit()


func _ready() -> void:
	var hull := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.8, 1.2, 5.0)
	hull.mesh = mesh
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color(0.55, 0.61, 0.67)
	hull.material_override = hull_mat
	add_child(hull)
	var cockpit := MeshInstance3D.new()
	var cockpit_mesh := BoxMesh.new()
	cockpit_mesh.size = Vector3(1.25, 0.55, 1.0)
	cockpit.mesh = cockpit_mesh
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.18, 0.5, 0.72)
	cockpit.material_override = glass
	cockpit.position = Vector3(0, 0.55, -1.45)
	add_child(cockpit)
