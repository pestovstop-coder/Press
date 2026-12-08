# PLACEHOLDER-002 — интеграция GLB-визуализаций

## Сцены для переиспользования

- `res://scenes/ships/civilian_cargo_placeholder.tscn`
- `res://scenes/ships/border_patrol_placeholder.tscn`
- `res://scenes/station/border_u12_placeholder.tscn`

Это визуальные контейнеры `Node3D`: они инстанцируют GLB и не содержат систем движения, сенсоров, идентификации или событий. Для ship wrappers применён единый bbox-center pivot; направлением носа остаётся `−Z`, `+Y` — вверх.

Исходные GLB оставлены без правки. Cargo wrapper применяет равномерный scale `38 / 36.8 = 1.0326087` и компенсирует исходный AABB-центр; patrol wrapper — `27 / 26.775 = 1.00840336` с аналогичной компенсацией. Это сохраняет пропорции и даёт целевые длины точно 38 и 27 м. Station wrapper сохраняет authored pivot на центральном операционном модуле, центрирует X/Z (исходный AABB уже центрирован по X/Z) и не меняет размер.

Исходные импортированные размеры по AABB (X × Y × Z):

| GLB | Исходный AABB, м | Wrapper result, м |
|---|---:|---:|
| Civilian cargo | 11.37 × 7.60 × 36.80 | 11.74 × 7.85 × 38.00 |
| Border patrol | 11.40 × 8.19 × 26.775 | 11.50 × 8.26 × 27.00 |
| Border U12 station | 192 × 55.25 × 154 | 192 × 55.25 × 154 |

Station anchor stays at its authored central core, rather than moving vertically to the center of the entire tower-inclusive bounding box. The footprint is centered on its operational core; the measurable outside envelope is still the full AABB.

## Визуальная тестовая сцена

Откройте `res://scenes/asset_gallery/placeholder_gallery.tscn` и запустите её отдельно из редактора (F6). ЛКМ + перетаскивание вращает камеру вокруг композиции; колесо меняет ортографический масштаб. Главная сцена проекта и игровая логика не менялись.

## Превью и ограничения проверки

В `assets/3d/placeholders/Previews/` находятся отдельные интеграционные рендеры трёх моделей, кораблей вместе, всех объектов вместе и станции с кораблями в метрическом масштабе. Они построены офлайн непосредственно из GLB с теми же равномерными scale/translation, что записаны в Godot wrappers; это не снимки окна Godot.

GLB повторно загружались через trimesh; компоненты имеют ненулевую геометрию, замкнутые поверхности и согласованную ориентацию граней. Godot 4.7.2 недоступен в рабочем окружении, поэтому импорт проекта, проверка типа импортированных ресурсов и запуск gallery-сцены не подтверждены в движке. Их нужно проверить локально в Godot 4.7.2 / Compatibility renderer.
