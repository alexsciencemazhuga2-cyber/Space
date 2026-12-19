# Space — мобильная 3D-космическая песочница (Godot 4.3+)

Полностью процедурный проект: все 3D-модели генерируются кодом при запуске
(внешние `.glb`/текстуры не нужны). Mobile renderer, GDScript, кастомные шейдеры.

## Что внутри

- **Главное меню** — вращающаяся планета с кольцами на фоне шейдерного звёздного неба,
  выбор цели полёта (Солнечная система + экзопланеты TRAPPIST-1e, Proxima b, Kepler-452b),
  пресеты качества Low/Medium/High, сохранения.
- **Полёт** — ньютоновская механика (тяга + гравитация, околопланетные орбиты),
  6DoF-управление, сканирование ресурсов, посадка.
- **Планета** — процедурный рельеф с биомами, камни/кристаллы/деревья,
  выживание (кислород, температура, радиация), крафт O2-баллонов и топлива.
- **Верстак ракеты** — модульная сборка (капсула, баки, двигатели, стабилизаторы),
  масса/тяга/Isp, дельта-V по Циолковскому, тяго-вооружённость, сохранение конструкции.
- **Графика** — кубосферы 24–64 сегмента, шейдеры атмосферы (Fresnel), процедурных
  континентов, облаков, колец с промежками, звёздного неба с Млечным Путём и
  объёмных туманностей; ACES tonemapping, bloom, SSAO/fog на высоком пресете,
  adaptive resolution (`scaling_3d`).
- **Мобильное управление** — два виртуальных джойстика (касания), крупные кнопки UI,
  ландшафтная ориентация; клавиатура продублирована для десктопа.

## Структура

```
project.godot            # конфиг, Mobile renderer, Autoload Game
export_presets.cfg       # пресет экспорта Android (APK, arm64)
scenes/                  # main_menu, flight, planet, workshop (.tscn)
scripts/
  game_state.gd          # Autoload: ресурсы, выживание, ракета, saves JSON, качество
  mesh_factory.gd        # процедурные модели: кубосфера, кольца, ракета, корабль, рельеф
  scene_kit.gd           # окружение космоса, Солнце, планета, туманности
  virtual_joystick.gd    # сенсорный джойстик
  main_menu.gd  flight.gd  planet_scene.gd  workshop.gd
shaders/                 # атмосфера, поверхность, облака, кольца, звёзды, туманности
tools/validate.gd        # headless-валидация ресурсов проекта
```

## Запуск в Godot

1. Открыть Godot **4.3+** → «Import» → выбрать папку проекта.
2. Нажать **F5** (главное меню) или открыть любую сцену из `scenes/` и F6.

Управление: левый джойстик — курс/движение, правый — крен, тяга и камера.
С клавиатуры: WASD/стрелки, Q/E — крен, Shift/Ctrl — тяга, F — сканирование.

## Сборка APK (Android)

Требования: Godot 4.3+, OpenJDK 17, Android SDK (platform 34, build-tools 34),
экспорт-шаблоны Godot для Android.

```bash
# 1. Экспорт-шаблоны: распаковать Godot_v4.3-stable_export_templates.tpz
#    в ~/.local/share/godot/export_templates/4.3.stable/

# 2. Указать пути в Editor Settings (или в ~/.config/godot/editor_settings-4.3.tres):
#    export/android/android_sdk_path = /path/to/android-sdk
#    export/android/java_sdk_path    = /path/to/jdk-17

# 3. Экспорт из терминала:
godot --headless --path . --export-debug "Android" build/space.apk
# или в редакторе: Project > Export > Android > Export Project as APK
```

APK устанавливается на Android 7.0+ (arm64-v8a). Для релиза:
export → «Export Project as AAB» и подпись ключом в Android Studio.

## Сохранения

JSON в `user://save.json` (на Android — внутреннее хранилище приложения):
ресурсы, кислород, конструкция ракеты, выбранная планета, пресет качества.
