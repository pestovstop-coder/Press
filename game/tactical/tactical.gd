extends Node3D

const FleetState = preload("res://core/fleet_state.gd")

@export var ship_visual: PackedScene


# При создании вида общий объект состояния остаётся у Game.
func show_fleet(fleet: FleetState) -> void:
	for ship in fleet.ships:
		var body := Node3D.new()
		body.name = ship.id
		body.transform = Transform3D(Basis(ship.orientation), ship.position_m)
		$Ships.add_child(body)
		var model := ship_visual.instantiate() as Node3D
		model.name = "Visual"
		body.add_child(model)
	if not fleet.ships.is_empty():
		$Camera.set_anchor(fleet.ships[0].position_m)
