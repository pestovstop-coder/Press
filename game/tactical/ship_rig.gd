extends Resource

const Mount = preload("res://tactical/mount.gd")

@export var visual: PackedScene
@export var callsign: String
@export var ship_class: String
@export var mounts: Array[Mount] = []


# Локальная коробка по габаритам, без коллизии по треугольникам модели.
func selection_box(model: Node3D) -> AABB:
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		parts.append(model)
	var box := AABB()
	for part: MeshInstance3D in parts:
		if part.mesh == null:
			continue
		var relative := model.get_parent_node_3d().global_transform.affine_inverse() * part.global_transform
		var bounds := relative * part.get_aabb()
		box = box.merge(bounds) if box.has_volume() else bounds
	return box
