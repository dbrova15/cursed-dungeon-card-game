# enemy_bone_hound_leap_v2

## Повторний огляд від 23 грудня 2026 року

Власник погодив [«Кидок Пса»](../../../../../game/assets/art/catacombs/overgrown/enemy_bone_hound_leap_v2.webp) з локально затемненою дальньою передньою лапою. Світловий орієнтир створено у OpenAI ImageGen на основі чинної ілюстрації. Із результату перенесено лише тональну правку. Контури лап, кігтів, ланцюга та решта кадру збережені. Модель і seed інструмент не повідомив.

При огляді повного кадру, збільшених лап і мініатюри ближня лапа відділяється від дальньої за тоном. Різниця помірна й добре видима на збільшенні. Ділянку дальньої лапи за корпусом і частину дальньої задньої лапи закрито. Рекомендація за Art Quality Control v1.0 — **APPROVED WITH MINOR ISSUES**. Власник погодив інтеграцію.

### Інтеграція

- Погоджений PNG 480 × 400 перетворено на WebP без втрат. Після імпорту в Godot декодовані пікселі ігрової текстури збігаються з PNG.
- Збережено шлях, UID `uid://ba0glavijbqb` і параметри імпорту. У бою `RunScreen.tscn`, вузол `Interface/HUD/Intent/Picture`, та в каталозі використано одну текстуру. Другий намір Кістяного Пса завдає 10 шкоди одним ударом.
- Пройшли 614 перевірок ProductionF, 622 перевірки RulesCatalog і 9 цільових перевірок завантаження текстури та її відображення в карті бою й каталогу. Додатково пройшло по 12 перевірок у Forward+ при 1280 × 720 і 1920 × 1080. Переглянуто кадри бою й каталогу.

| Файл | SHA-256 |
|---|---|
| Попередній WebP | `ee7a6c0691dba46c7fea8a1b28d0f9bae7c60a5861664aea7b17c48f0c74e077` |
| Погоджений PNG | `a77739c4a6e8030c9a33a7537dfbf60285effdf17e1f99354ed2cc843abd24f1` |
| Ігровий WebP | `248e79e7904518c39bafb940d5b5e140dbd1ba0e7e3f0b07f93514e005ba6d41` |

### Запит для світлового орієнтира

```text
Use case: precise-object-edit. This single supplied painting is the only edit target, the current 6:5 landscape artwork for the card “Hound's Leap” (Кидок Пса). Return the complete original composition with an extremely localized lighting adjustment.

On the right of the picture, the hound has two extended front legs. The closer foreleg is the LOWER diagonal one, ending around (87%,55%); the more distant foreleg is the UPPER one, ending around (91%,50%). The two overlap around the middle of their length, just to the right of the breastbone. Shade only the visible distant UPPER foreleg over the interval from roughly (63%,43%) to (88%,49%), and let the shadow fade on its paw. Lower the values of that far bony forearm slightly, around 15 to 22 percent, with a restrained soft umber-gray shadow. Keep enough light on the far wrist and claws to trace the entire limb. Emphasize the natural shadow separation immediately behind the near limb and the existing narrow dark gap between them. At tiny card size a viewer should see two distinct parallel forelimbs. Preserve the current brighter edge of the near front leg. No new highlights, no added outline, no new fog, no black silhouettes.

This is a tonal adjustment only: preserve the two actual contours, length, width, alignment, angle, bones, joints, wrists and claw count exactly; do not draw another limb, cut away bone, warp a joint, or move either paw. Leave the existing bone palette, face, fur and ears, eyes, ribs, hind legs, collar, chains, floor, mist, arrangement of arches, exposure and full composition as on the input. One unframed painterly illustration with the exact source framing, no labels or UI.
```

## Первинний огляд від 3 грудня 2026 року

- Дата огляду — 2026-12-03.
- Файл — `game/assets/art/catacombs/overgrown/enemy_bone_hound_leap_v2.webp`.
- Тип і використання — Наміри ворогів. `game/data/content/enemies.json#enemy_bone_hound/actions/1 → EnemyIntent → HUD.intent_art_id → карта наміру й ArenaPlay.resolve_localized`.
- Стандарт — Art Direction і Art Quality Control v1.0. Масштаби та умови огляду — Окрема мініатюра, повний кадр і збільшена ділянка; Кадр Godot Forward+.
- Докази — [Доказ 1](../evidence/720-enemies.jpg).
- Генератор, seed і вихідний бриф — дані для цього арту в аудиті не встановлено.

### Оцінки

| Критерій | Бал із 10 |
| --- | --- |
| Стиль | 7 |
| Анатомія | 8 |
| Матеріали | 8 |
| Освітлення | 7 |
| Перспектива | 8 |
| Ієрархія деталей | 7 |
| Читабельність у грі | 8 |
| Загальна оцінка | 7 |

Візуальний шум — високий на череві.

### Знахідки

- **MAJOR · CONFIRMED.** Численні краплі під ребрами й пащею разом зі смугою туману у нижній третині розсіюють увагу від лінії польоту.

- **UNVERIFIABLE/OBSCURED.** Дальня задня лапа частково перекрита, момент приземлення поза кадром.

### Що зберегти

Корпус витягнуто в стрибку, нашийник і ребра з портрета збережені. Позу можна розпізнати без назви.

### Корекція і приймання

Локальна корекція кольору й дрібного слизу в Krita. Усі три дії виразні. Череп, ребра й нашийник впізнавані, видима паща одна, кігті не затьмарюють обличчя.

Перевірка після правки — Порівняння портрета і трьох дій в HUD та збільшені ділянки пащі й ближньої лапи.

Рекомендація — **REVISION REQUIRED**. Поточну технічну прив’язку встановлено в інвентарі. Художній випуск кандидата залежить від повторної перевірки та рішення власника. Пов’язане завдання — [ART-P1-03](../ART_CORRECTION_ROADMAP.md).
