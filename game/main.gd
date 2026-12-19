extends Node

const FleetState = preload("res://core/fleet_state.gd")

var fleet := FleetState.new()


func _ready() -> void:
	fleet.ships.append(FleetState.Ship.new(&"Rubezh", Vector3.ZERO))
	$Tactical.show_fleet(fleet)
