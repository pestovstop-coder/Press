extends RefCounted
## Единое время операции. Один импульс stepped соответствует одному шагу мира.

signal stepped(delta: float)
signal speed_changed(speed: int)

var elapsed_seconds := 0.0
var speed: int:
	get:
		return 0 if _paused else _running_speed

var _paused := false
var _running_speed := 1


func set_speed(value: int) -> void:
	if value not in [0, 1, 2] or value == speed:
		return
	_paused = value == 0
	if not _paused:
		_running_speed = value
	speed_changed.emit(speed)


func toggle_pause() -> void:
	set_speed(_running_speed if _paused else 0)


func advance(delta: float) -> void:
	# На паузе нет ни шага с нулевым delta, ни долга времени.
	# При 2× весь мир выполняет два шага обычной длительности.
	for i in speed:
		elapsed_seconds += delta
		stepped.emit(delta)
