extends Button
## Один элемент списка. Повторный выбор не снимает выделение.

const Fleet = preload("res://core/fleet_state.gd")
signal requested(ship: Fleet.Ship, focus: bool)

var ship: Fleet.Ship
var highlighted := false
var _level := -99
@onready var focus_button: Button = $Focus


func _ready() -> void:
	pressed.connect(func(): requested.emit(ship, false))
	focus_button.pressed.connect(func(): requested.emit(ship, true))
	focus_button.draw.connect(_draw_focus)


func bind_ship(item: Fleet.Ship) -> void:
	ship = item
	$Name.text = ship.callsign
	$Class.text = ship.ship_class
	refresh()


func refresh() -> void:
	if _level != ship.level:
		_level = ship.level
		$Level.text = "УР. %s" % ("+1" if _level > 0 else str(_level))


func mark(chosen: bool, over: bool) -> void:
	highlighted = over
	set_pressed_no_signal(chosen)
	$Level.theme_type_variation = &"Accent" if chosen else &"Small"
	queue_redraw()


func _draw() -> void:
	var color := get_theme_color("font_color", "Accent" if button_pressed else "Small")
	if button_pressed:
		draw_rect(Rect2(0, 0, 3, size.y), color)
	elif highlighted:
		draw_rect(Rect2(Vector2.ZERO, size), color, false, 1)
	# Условный силуэт в плане, общий для всех временных сборок.
	var origin := Vector2(26, size.y * 0.5)
	var half := PackedVector2Array([Vector2(1, -17), Vector2(5, -12), Vector2(6, -2),
		Vector2(10, 5), Vector2(10, 11), Vector2(6, 9), Vector2(5, 15), Vector2(1, 15)])
	for side in [-1, 1]:
		var points := PackedVector2Array()
		for p in half:
			points.append(origin + Vector2(p.x * side, p.y))
		draw_colored_polygon(points, color)


func _draw_focus() -> void:
	var c := focus_button.size * 0.5
	var ink := get_theme_color("font_color", "Accent" if focus_button.is_hovered() else "Small")
	focus_button.draw_arc(c, 7, 0, TAU, 28, ink, 1.35, true)
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		focus_button.draw_line(c + dir * 5, c + dir * 11, ink, 1.35, true)
