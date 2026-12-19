extends Resource
## Параметры движения в метрах, секундах и градусах.

@export_range(0.1, 1000.0, 0.1, "or_greater") var max_speed := 40.0
@export_range(0.1, 100.0, 0.1, "or_greater") var acceleration := 8.0
@export_range(0.1, 100.0, 0.1, "or_greater") var braking := 10.0
@export_range(0.1, 360.0, 0.1) var turn_deg_s := 36.0
@export_range(0.1, 200.0, 0.1, "or_greater") var climb_speed := 12.0
@export_range(0.1, 100.0, 0.1, "or_greater") var climb_acceleration := 5.5
