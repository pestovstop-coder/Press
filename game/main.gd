extends Node

const FleetState = preload("res://core/fleet_state.gd")
const Movement = preload("res://core/movement.gd")

@export_range(5.0, 500.0, 1.0, "or_greater") var level_spacing_m := FleetState.DEFAULT_SPACING_M
@export var flight: FleetState.Profile = preload("res://assets/ships/rubezh_flight.tres")

var fleet := FleetState.new()


func _ready() -> void:
	fleet.level_spacing_m = level_spacing_m
	var ship := FleetState.Ship.new(&"Rubezh", Vector3.ZERO, flight)
	if not $Tactical.rig.callsign.is_empty():
		ship.callsign = $Tactical.rig.callsign
	ship.ship_class = $Tactical.rig.ship_class
	fleet.ships.append(ship)
	$Tactical.show_fleet(fleet)


func _physics_process(delta: float) -> void:
	for ship in fleet.ships:
		Movement.step(ship, fleet.level_spacing_m, delta)
	$Tactical.sync_poses()
