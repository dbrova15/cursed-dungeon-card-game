# Cursed Dungeon — Забуті Катакомби

Однокористувацький похмурий фентезійний roguelike deckbuilder українською та англійською.

## Запуск

Відкрийте [project.godot](project.godot) у Godot 4.7 із рендерером Forward Plus. Базова роздільність інтерфейсу — 1280×720.

```sh
godot --path .
```

## Карта проєкту

| Де | Що містить |
| --- | --- |
| [GameShell.tscn](game/bootstrap/GameShell.tscn) | Точка входу, головне меню й пауза. |
| [RunScreen.tscn](game/RunScreen.tscn) | Екран забігу, ігрове поле й HUD. |
| [game/run](game/run), [game/battle](game/battle), [game/state](game/state) | Маршрут, фази, правила бою та стан. |
| [game/data](game/data), [game/localization](game/localization) | Ігрові дані та переклади. Чинний маршрут описаний у [правилах v11](game/data/dungeons/dungeon_demo_v11.json). [Правила v1](docs/archive/rules/dungeon_demo_v1.json) збережені для історії. |
| [tests](tests) | Регресійні прогони та [діагностичний перегляд «Останньої молитви»](tests/preview/TheLastPrayerPreview.tscn). |
| [Арт-документація](docs/art/README.md), [архів ілюстрацій](docs/art/archive/README.md) | Художні стандарти, референси й попередні ілюстрації. |

## Перевірки

```sh
godot --headless --path . --editor --import
godot --headless --path . res://tests/Mvp.tscn
godot --headless --path . res://tests/LocalizationMvp.tscn
godot --headless --path . res://tests/PauseMvp.tscn
godot --headless --path . res://tests/GamepadMvp.tscn
godot --headless --path . res://tests/Balance.tscn
godot --headless --path . --script res://tests/the_last_prayer_smoke_test.gd
```

Команди розширеного аналізу, повтор окремого seed й порівняння звітів описані в [документації симулятора](docs/balance-simulator.md).

Для Linux-експорту використовується пресет [Linux](export_presets.cfg). Локальні збірки можна зберігати в `build/`.

Файли `.uid` зберігають ідентифікатори ресурсів Godot. Git ігнорує кеш `.godot/` і нові файли `*.import` у всьому проєкті. Раніше додані `.import` залишаються відстежуваними.
