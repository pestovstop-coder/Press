extends Node

const FleetState = preload("res://core/fleet_state.gd")
const TacticalClock = preload("res://core/tactical_clock.gd")
const Movement = preload("res://core/movement.gd")

@export_range(5.0, 500.0, 1.0, "or_greater") var level_spacing_m := FleetState.DEFAULT_SPACING_M
@export var flight: FleetState.Profile = preload("res://assets/ships/rubezh_flight.tres")

var clock := TacticalClock.new()
var fleet := FleetState.new()


func _ready() -> void:
	fleet.level_spacing_m = level_spacing_m
	var ship := FleetState.Ship.new(&"Rubezh", Vector3.ZERO, flight)
	if not $Tactical.rig.callsign.is_empty():
		ship.callsign = $Tactical.rig.callsign
	ship.ship_class = $Tactical.rig.ship_class
	fleet.ships.append(ship)
	clock.stepped.connect(_step_world)
	$Tactical.show_fleet(fleet)
	$Tactical/HUD/TimeControls.bind_clock(clock)


func _physics_process(delta: float) -> void:
	clock.advance(delta)
	$Tactical.sync_poses()


# Общая точка обновления игровых систем в порядке одного тактического шага.
func _step_world(delta: float) -> void:
	for ship in fleet.ships:
		Movement.step(ship, fleet.level_spacing_m, delta)
