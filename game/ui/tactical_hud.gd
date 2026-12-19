extends Control
## HUD читает состояние и передаёт запросы контроллеру тактической сцены.

const Fleet = preload("res://core/fleet_state.gd")
const Card = preload("res://ui/ship_card.gd")
const CARD_SCENE = preload("res://ui/ship_card.tscn")

signal ship_requested(ship: Fleet.Ship, focus: bool)
signal command_requested(key: Key)

var selected: Fleet.Ship
var _fleet: Fleet
var _hovered: Fleet.Ship
var cards: Dictionary[StringName, Card] = {}


func _ready() -> void:
	%Lower.pressed.connect(command_requested.emit.bind(KEY_Q))
	%Raise.pressed.connect(command_requested.emit.bind(KEY_E))
	%Brake.pressed.connect(command_requested.emit.bind(KEY_B))
	%Brake.tooltip_text = "Погасить горизонтальный ход, сохранив приказ по высоте"
	resized.connect(_fit_list)


func bind_fleet(state: Fleet) -> void:
	_fleet = state
	for ship in state.ships:
		var card := CARD_SCENE.instantiate() as Card
		%Cards.add_child(card)
		card.bind_ship(ship)
		card.requested.connect(ship_requested.emit)
		cards[ship.id] = card
	%Count.text = "%02d" % cards.size()
	_fit_list()


func _fit_list() -> void:
	if cards.is_empty():
		return
	var gap: int = %Cards.get_theme_constant("separation")
	var stride: float = %Cards.get_child(0).get_combined_minimum_size().y + gap
	var rows := clampi(floori(size.y * 0.55 / stride), 1, 8)
	%Scroll.custom_minimum_size.y = mini(rows, cards.size()) * stride - gap
	$Roster.size.y = 0


func set_selected(ship: Fleet.Ship) -> void:
	if selected != null:
		cards[selected.id].mark(false, selected == _hovered)
	selected = ship
	$Info.visible = ship != null
	$Commands.visible = ship != null
	if ship != null:
		var card := cards[ship.id]
		card.mark(true, ship == _hovered)
		%Scroll.ensure_control_visible(card)
	_refresh()


func hovered_ship() -> Fleet.Ship:
	var over := get_viewport().gui_get_hovered_control()
	if over and over.get_parent() is Card:
		over = over.get_parent()
	return over.ship if over is Card else null


func highlight(ship: Fleet.Ship) -> void:
	if _hovered == ship:
		return
	if _hovered != null:
		cards[_hovered.id].mark(_hovered == selected, false)
	_hovered = ship
	if ship != null:
		cards[ship.id].mark(ship == selected, true)


func _refresh() -> void:
	if selected == null:
		$Debug.text = ""
		return
	$Info.refresh(selected, _fleet.level_spacing_m)
	%Lower.disabled = selected.level_after(-1) == selected.target_level
	%Raise.disabled = selected.level_after(1) == selected.target_level
	%Brake.disabled = not selected.has_course and Vector2(selected.velocity.x, selected.velocity.z).is_zero_approx()
	if $Debug.visible:
		$Debug.text = "%s   XYZ %s м   V %s м/с\nУскорение %s м/с²   Рыскание %.2f °/с" % [
			selected.id, selected.position_m.snappedf(0.1), selected.velocity.snappedf(0.1),
			selected.local_acceleration.snappedf(0.1), rad_to_deg(selected.yaw_rate)]


func _process(_delta: float) -> void:
	for id in cards:
		cards[id].refresh()
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		$Debug.visible = not $Debug.visible
		get_viewport().set_input_as_handled()
