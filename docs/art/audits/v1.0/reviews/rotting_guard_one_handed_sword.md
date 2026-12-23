# Одноручний меч Гнилого Сторожа

23 грудня 2026 року власник погодив ілюстрації трьох карт. Еталон форми — [«Прикритий удар»](enemy_rotting_guard_guarded_strike_slime.md#два-мечі-гнилого-сторожа). На «Ударі Сторожа» вкорочено руків’я, на «Бойовій стійці» й «Подвійному ударі» — клинки. Гарди, навершя, хват і контури звірено з еталоном з урахуванням ракурсу.

| Карта | Ігровий ресурс | Розмір | SHA-256 нового WebP |
|---|---|---|---|
| Удар Сторожа | `enemy_rotting_guard_strike_slime.webp` | 480 × 400 | `ea22ff1373c08636f6ed9dc90cf02ba3bd1f0926460fc901660fc9b37e9a23c5` |
| Бойова стійка | `enemy_rotting_guard.intent.d.webp` | 396 × 332 | `194edf1a0741990e6c6eda5738b503dae17c989622c0a4430dca0d59b469c2e9` |
| Подвійний удар | `enemy_rotting_guard.intent.e.webp` | 396 × 332 | `28bbdbcdd509120519461112d65600b742d28c0f8ff08fe3f30c0883c6ff7621` |

Ресурси збережено в `game/assets/art/catacombs/overgrown/` за наявними ID та UID. Локальні архівні копії побайтово збігаються з версіями в історії Git. [Удар Сторожа](https://github.com/dbrova15/cursed-dungeon-card-game/blob/504c3d9d8a3f9482e8df4784ba5f382a56ec736e/game/assets/art/catacombs/overgrown/enemy_rotting_guard_strike_slime.webp) · [Бойова стійка](https://github.com/dbrova15/cursed-dungeon-card-game/blob/504c3d9d8a3f9482e8df4784ba5f382a56ec736e/game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.d.webp) · [Подвійний удар](https://github.com/dbrova15/cursed-dungeon-card-game/blob/504c3d9d8a3f9482e8df4784ba5f382a56ec736e/game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.e.webp).

## Художній огляд

За [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) і [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md) переглянуто повні кадри, збільшені мечі та макети у справжніх рамці й масштабі карти.

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Геометрія й спорядження | 9,0 | Напрямки клинків збережено. Після приведення руків’їв до спільного масштабу видима довжина клинків на 5–7% менша від еталона. |
| Анатомія та хват | 9,0 | Видимі пальці огортають руків’я. Закриті ділянки хвату й кріплення щитів неперевірювані. |
| Композиція й читабельність | 9,2 | Усі три клинки залишилися в межах кадру. Для «Подвійного удару» збережено два сліди замаху. |
| Стиль і матеріали | 9,0 | Матовий метал, кулясті навершя й округлі гарди узгоджено з еталоном. Є локальні відмінності у відблисках. |
| Технічна готовність | 9,5 | Збережено пропорції текстур. WebP після декодування збігаються з підготовленими PNG. |

**Рекомендація QC — APPROVED WITH MINOR ISSUES.** Різницю видимих пропорцій і фактур переглянуто до інтеграції. Макети погодив власник.

## Перевірка в Godot

Godot 4.7.2. Пройшло 614 перевірок Production F, 622 перевірки правил і каталогу та 22 цільові перевірки сцени бою й каталогу. Для Гнилого Сторожа перевірено грані кубика 1, 4 і 5. Той самий імпортований ресурс відображається у `game/RunScreen.tscn`, вузол `Interface/HUD/Intent/Picture`, та в каталозі намірів. Імпортовані пікселі збігаються з погодженими й підготовленими PNG. Редактор повідомив, що не зміг відкрити локальні сокети в пісочниці. Імпорт ресурсів завершився, а ігрові перевірки пройшли без помилок.

У Forward+ пройшло по 31 перевірці при 1280 × 720 і 1920 × 1080. Переглянуто вирізки трьох карт із бойового HUD на обох роздільностях та кадр каталогу намірів.

## Походження та запити

OpenAI ImageGen. Референси — затверджений «Прикритий удар», попередні ігрові ілюстрації й локальна геометрична розмітка. Модель і seed інструмент не повернув, окрему ліцензію для цієї генерації не повідомлено. Погоджені повні PNG збережено окремо від ігрових ресурсів.

```text
## Удар Сторожа

Visual asset retouch for an original fantasy card illustration. Image 1 is the entire only target to edit. Image 2 is the approved one-handed sword reference for silhouette, patinated steel, narrow shallow-bowed guard, dark leather wrap and spherical pommel. Image 3 is the placement guide on Image 1 at the same scale: dashed line for the sword axis, warm dot for the blade tip, warm arc for the guard, and warm circle for the pommel. Render none of those guide marks. Retouch only the depicted sword. Match the complete sword design to the reference. The current grip protrudes too far behind the fist. Retain the same hand and finger placement and have the grip end immediately after the last finger. Bring the small spherical pommel toward that finger, near the outlined warm circle in the guide. The pommel should be just clear of the finger silhouette. Keep the blade angled to upper right and its tip close to its current location. It should have a straight, evenly tapering steel silhouette and a muted steel highlight like the reference. At the base use the curved dark crossguard from the reference with the ends slightly toward the tip. Keep its seat at the existing junction adjacent to the hand. Approximate visible blade length is just under three times the grip measured from the guard to the center of the pommel. Preserve the whole painting in its original framing and aspect ratio, its grip and blade direction, subject, surroundings, lighting and painterly detail. No additions, text, or new elements.

## Бойова стійка

Visual asset retouch for an original fantasy card illustration. Image 1 is the entire only target to edit. Image 2 is the approved one-handed sword reference for silhouette, patinated steel, narrow shallow-bowed guard, dark leather wrap and spherical pommel. Image 3 is the placement guide on Image 1 at the same scale: dashed line for the sword axis, warm dot for the blade tip, warm arc for the guard, and warm circle for the pommel. Render none of those guide marks. Retouch only the depicted sword. Keep the existing one-handed grip, wrist, crossguard seat, round pommel location, pose, shield, and nearly horizontal pointing direction precisely. Shorten the depicted blade by approximately 20 percent along its existing axis: start the blade at the existing guard and end its newly redrawn even taper at the orange dot. Remove the remnant of the original point and recover the dark background there. Copy the approved one-handed design: dark steel with a fine bevel and shallow rounded crossguard ends turning slightly in the direction of the blade. Keep the same thickness at the seat, the original shield edge and all rivets. Do not introduce a second grip or shift the sword higher or lower. Preserve the whole painting in its original framing and aspect ratio, its grip and blade direction, subject, surroundings, lighting and painterly detail. No additions, text, or new elements.

## Подвійний удар

Visual asset retouch for an original fantasy card illustration. Image 1 is the entire only target to edit. Image 2 is the approved one-handed sword reference for silhouette, patinated steel, narrow shallow-bowed guard, dark leather wrap and spherical pommel. Image 3 is the placement guide on Image 1 at the same scale: dashed line for the sword axis, warm dot for the blade tip, warm arc for the guard, and warm circle for the pommel. Render none of those guide marks. Retouch only the depicted sword. Keep the exact existing fingers, wrist, pose, blade direction down-right, round shield behind the shoulder and both dusty movement trails. Trim the blade length just a little (around 7 to 9 percent) by redrawing the straight taper to the orange point along the original axis. Replace the drum-shaped cap with the small spherical dark metal pommel shown in the reference, right at the marked center. Match the subtle even curve and simple blunt rounded ends of the reference guard. Keep the blade, grip and pommel centered on the same straight axis with the hand wrapping it as before. Preserve the current action and image geometry. Preserve the whole painting in its original framing and aspect ratio, its grip and blade direction, subject, surroundings, lighting and painterly detail. No additions, text, or new elements.

## Удар Сторожа · уточнення

Micro-retouch of an original fantasy card illustration. Image 1 is the only complete image being edited. Image 2 is the canonical design of the decorative sword. Lock Image 1's exact blade tip, angle and full length, framing, anatomy, finger positions, wrist, light and background. Change only the small pommel and crossguard. The pommel can be about 10 percent smaller and immediately closer to the little finger: its center should sit about 18 to 22 pixels up-right along the grip axis compared with Image 1, while remaining just outside the fingers. On the 1374 by 1145 canvas this is approximately (408,976). The short leather grip stays under the original fingers; do not reshape or move any bones. Keep a small spherical dark-steel pommel and the visual straight-line alignment of blade, grip and pommel. Refine the small crossbar into one smooth shallow arc with equal blunt rounded ends turned gently toward the blade, closely matching the canonical example; keep it slim, dark steel and seated at its existing location. Keep the painting as close as technically possible to Image 1 everywhere else. Return the entire painting without text, symbols or extra elements.

```
