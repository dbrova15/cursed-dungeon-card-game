# Cursed Dungeon — Забуті Катакомби

Однокористувацький похмурий фентезійний roguelike deckbuilder українською та англійською.

## Запуск

Відкрийте [project.godot](project.godot) у Godot 4.7 із рендерером Forward Plus. Базова роздільність інтерфейсу — 1280×720.

```sh
godot --path .
```

## Експериментальний лабіринт

Запуск у редакторській або debug-версії. Оберіть «Нова гра», героя та підтвердьте вступ.

```sh
godot --path . -- --maze --maze-seed 201
```

Аргумент `--maze-seed` необов’язковий. Звичайний запуск використовує `linear`. Параметри лабіринту зібрано в секції `maze` файлу [dungeon_demo_v13_1.json](game/data/dungeons/dungeon_demo_v13_1.json).

```sh
godot --headless --path . res://tests/maze/MazeGeneration.tscn -- --seed 201
godot --headless --path . res://tests/maze/MazeGeneration.tscn
godot --headless --path . res://tests/maze/MazeFlow.tscn
```

Перший прогін виводить карту й метрики одного seed. Другий перевіряє по 1 000 seed з ризикованими кімнатами та без них. Третій перевіряє рух, повернення, втечу, фінал і серіалізацію стану. Збереження забігів на диск у цьому режимі ще не підключене.

### Історія плейтестів

Debug-збірка автоматично створює окремий файл `user://playtests/runs/*.jsonl` для кожного забігу в `maze` або `linear`. Початковий рядок містить seed і параметри, далі записуються ігрові події. Рядок `run_end` містить результат, активний час, час пауз, прогрес і лічильники. Українська й англійська локалі використовують однакові ключі журналу.

На Linux із типовим розташуванням даних ці файли з’являються в `~/.local/share/godot/app_userdata/Cursed Dungeon Card Game/playtests/runs/`. Якщо гру запущено з окремим `XDG_DATA_HOME`, журнал зберігається в ньому. У разі аварійного виходу файл може завершуватися останньою зафіксованою подією.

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
