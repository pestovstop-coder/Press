# Space Visual Prototype — У12 (task 001)

## Запуск
1. Откройте Godot 4.7.2 (или совместимую версию 4.2+).
2. Выберите папку `space-visual-prototype/` как проект (`Project Manager → Import/Scan` или `Open Project`).
3. Убедитесь, что рендерер установлен в **GL Compatibility** (`Project Settings → Rendering → Renderer → Rendering Method → gl_compatibility`).
4. Откройте сцену `scenes/space_prototype.tscn` или запустите через `Run Project` (если `main_scene` задан в `project.godot`).

## Управление камерой (только для осмотра)
- **ЛКМ / Средняя кнопка** — вращение камеры вокруг сцены (круговая орбита).
- **Колёсико** — приближение / отдаление.
- **ПКМ + движение** — ограниченное панорамирование.
- Камера нацелена на планету; при необходимости измените `target` в узле `DevCamera`.

## Структура сцены
- `SpacePrototype` (корень)
  - `WorldEnvironment` — небо + постобработка (голубое свечение, мягкий ambient)
  - `Sun` (`DirectionalLight3D`) — условное солнце с тенями
  - `DevCamera` — свободная камера разработчика (`scripts/free_camera.gd`)
  - `Setup` (`scripts/setup.gd`) — синхронизирует направление солнца с шейдером планеты
  - `Planet` — сфера с процедурным шейдером (`shaders/planet.gdshader`)
  - `Clouds` — слой облаков (`shaders/cloud.gdshader`, прозрачность)
  - `StarsMid` — средняя звёздная сфера (r=400)
  - `StarsNear` — близкая звёздная сфера (r=220)
  - `Station` — куб-прокси станции У12 (`StandardMaterial3D`, тёмная сталь)

## Шейдеры и эффекты
- `shaders/sky.gdshader` — процедурное небо с градиентом, очень далёкими звёздами и мягкими газовыми структурами (без неона).
- `shaders/planet.gdshader` — процедурная поверхность с контрастом освещённая/ночная сторона, терминатор (`smoothstep`), атмосферное свечение (френель), слабый бликовый блик.
- `shaders/starfield.gdshader` — процедурное звёздное поле на сферах, `cull_front` для просмотра изнутри, разные `seed` для слоёв глубины.
- `shaders/cloud.gdshader` — простое процедурное облачное покрытие (низкая прозрачность, минимальный overdraw).

## Архитектура орбит (будущее)
- `scripts/orbit_system.gd` — изолированный интерфейс `OrbitSystem.get_transform(params, time)`.
- `scripts/orbit_data.gd` — ресурс с параметрами орбиты (`radius`, `speed`, `phase`, `inclination`, `elevation`).
- Сцена не содержит жёстких орбитальных позиций в игровой логике: объекты могут в будущем получать `global_transform` из `OrbitSystem` в `_process` или через индуктор.

## Производительность (оценка)
- Один основной шейдер неба + две звёздные сферы + планета с одним шейдером + одна сфера облаков + один свет с тенями + простой куб.
- Ожидается стабильная работа на средних GPU (РТХ 3060 и слабее) в разрешении 1280×720, с отключённым или умеренным bloom (уже включён в `Environment`).
- Если требуется упрощение: отключите `Clouds`, уменьшите `radial_segments` у сфер или замените звёздные сферы на одну с меньшей плотностью.
- Не используются несовместимые с GL Compatibility эффекты (нет volumetric fog, нет complex hair, нет screen-space refraction).

## Известные ограничения и проблемы
- Пользователь не имеет Godot в песочнице Arena; проверка проведена только по содержимому файлов и синтаксису `.tscn`/`.gdshader`. Рекомендуется открыть проект локально.
- Камера разработчика (`free_camera.gd`) — временное решение для осмотра, не для финальной игры.
- Станция — только куб; настоящая геометрия ожидается из Blender.
- Шейдер планеты использует `noise(vec2)` — не сложная 3D-шумовая функция, но даёт читаемые контрасты.
- При очень близком приближении (`distance < 50`) терминатор может выглядеть резким из-за `smoothstep`; увеличьте `min_distance` или добавьте `depth_prepass_alpha` для облаков.

## Файлы, изменённые / новые
- `space-visual-prototype/project.godot`
- `space-visual-prototype/scenes/space_prototype.tscn`
- `space-visual-prototype/scripts/free_camera.gd`
- `space-visual-prototype/scripts/setup.gd`
- `space-visual-prototype/scripts/orbit_system.gd`
- `space-visual-prototype/scripts/orbit_data.gd`
- `space-visual-prototype/shaders/sky.gdshader`
- `space-visual-prototype/shaders/planet.gdshader`
- `space-visual-prototype/shaders/starfield.gdshader`
- `space-visual-prototype/shaders/cloud.gdshader`
- `space-visual-prototype/assets/icon.svg`
- `space-visual-prototype/README_PROTOTYPE.md` (этот файл)

## Ветка и коммиты
- Рабочая ветка: `arena/space-visual-prototype` (создана от `origin/arena/space-visual-prototype`)
- Базовый HEAD: `bf126249545c292daca950bf77df2f537846d308` (совпадает с `docs/regulations-factions-workstation` и `arena/space-visual-prototype` на GitHub)
- Предыдущая локальная ветка: `arena/de57a0bf-press` (оставлена нетронутой, не удалена)
