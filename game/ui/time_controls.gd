extends PanelContainer
## Тактическое время не зависит от выделения корабля.

const Clock = preload("res://core/tactical_clock.gd")

var _clock: Clock
var _shown_second := -1


func bind_clock(clock: Clock) -> void:
	_clock = clock
	$Row/Pause.pressed.connect(clock.toggle_pause)
	$Row/Normal.pressed.connect(_choose.bind(1))
	$Row/Double.pressed.connect(_choose.bind(2))
	clock.speed_changed.connect(_show_speed)
	_show_speed(clock.speed)
	show()


func _choose(speed: int) -> void:
	if speed == _clock.speed:
		# Повторное нажатие активной кнопки не снимает подсветку.
		_show_speed(speed)
	else:
		_clock.set_speed(speed)


func _show_speed(speed: int) -> void:
	$Row/Pause.set_pressed_no_signal(speed == 0)
	$Row/Normal.set_pressed_no_signal(speed == 1)
	$Row/Double.set_pressed_no_signal(speed == 2)


func _process(_delta: float) -> void:
	if _clock == null:
		return
	var seconds := floori(_clock.elapsed_seconds + 0.000001)
	if seconds != _shown_second:
		_shown_second = seconds
		$Row/Elapsed.text = "%02d:%02d:%02d" % [floori(seconds / 3600.0), floori(seconds / 60.0) % 60, seconds % 60]


func _unhandled_key_input(event: InputEvent) -> void:
	if _clock == null or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_SPACE:
			_clock.toggle_pause()
		KEY_1, KEY_KP_1:
			_clock.set_speed(1)
		KEY_2, KEY_KP_2:
			_clock.set_speed(2)
		_:
			return
	get_viewport().set_input_as_handled()
