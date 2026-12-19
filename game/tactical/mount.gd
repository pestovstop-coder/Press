extends Resource
## Путь от корня Visual. Ось силы в локальных координатах узла крепления.

@export var path: NodePath
@export_enum("Оборудование", "Маршевый", "Маневровый", "Оружейный") var kind := 0
@export var thrust_axis := Vector3.ZERO
@export_range(0.0, 1000000.0, 1.0, "or_greater") var thrust_n := 0.0
@export var effect_path: NodePath
