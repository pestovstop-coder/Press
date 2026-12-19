extends Resource
## Параметры движения в метрах, секундах и градусах.

@export_range(0.1, 1000.0, 0.1, "or_greater") var max_speed := 40.0
@export_range(0.1, 100.0, 0.1, "or_greater") var acceleration := 5.0
@export_range(0.1, 100.0, 0.1, "or_greater") var lateral_acceleration := 2.0
@export_range(0.1, 100.0, 0.1, "or_greater") var braking := 8.0
@export_range(0.1, 360.0, 0.1) var turn_deg_s := 15.0
@export_range(0.1, 180.0, 0.1) var turn_accel_deg_s2 := 12.0
@export_range(1.0, 80.0, 1.0) var thrust_cutoff_deg := 24.0
@export_range(0.1, 200.0, 0.1, "or_greater") var climb_speed := 18.0
@export_range(0.1, 100.0, 0.1, "or_greater") var climb_acceleration := 6.0
