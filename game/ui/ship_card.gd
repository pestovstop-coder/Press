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
	# План корпуса. Две половины, просвет в носу и кормовые сопла.
	var origin := Vector2(26, size.y * 0.5)
	var half := PackedVector2Array([Vector2(-16, 0), Vector2(10, 0), Vector2(11, 1),
		Vector2(19, 1), Vector2(16, 4), Vector2(3, 5), Vector2(-1, 8),
		Vector2(-14, 8), Vector2(-16, 6)])
	for side in [-1, 1]:
		var points := PackedVector2Array()
		for p in half:
			points.append(origin + Vector2(p.x, p.y * side))
		draw_colored_polygon(points, color)
		draw_line(origin + Vector2(-19, side * 2), origin + Vector2(-19, side * 6), color, 2)
		draw_line(origin + Vector2(-14, side * 4), origin + Vector2(-3, side * 4), Color("182026"), 1)
	draw_circle(origin, 2, Color("182026"))


func _draw_focus() -> void:
	var c := focus_button.size * 0.5
	var ink := get_theme_color("font_color", "Accent" if focus_button.is_hovered() else "Small")
	focus_button.draw_arc(c, 7, 0, TAU, 28, ink, 1.35, true)
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		focus_button.draw_line(c + dir * 5, c + dir * 11, ink, 1.35, true)
