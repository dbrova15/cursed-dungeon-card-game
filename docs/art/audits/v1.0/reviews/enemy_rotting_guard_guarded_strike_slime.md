# «Прикритий удар» · Гнилий Сторож

23 грудня 2026 року · огляд Codex · `enemy_rotting_guard_guarded_strike_slime`.

Власник погодив другий [макет ілюстрації](../../../../../game/assets/art/catacombs/overgrown/enemy_rotting_guard_guarded_strike_slime.webp) з узгодженою віссю меча, гардою з м’яким вигином і кулястим навершям. Еталон деталей — чинний [«Важкий замах»](../../../../../game/assets/art/catacombs/overgrown/enemy_rotting_guard_heavy_swing_straight.webp). Позу, щит і загальну композицію взято з попередньої версії «Прикритого удару».

## Еталон гарди Гнилого Сторожа

23 грудня 2026 року власник затвердив «Прикритий удар» як еталон форми гарди для всіх карт Гнилого Сторожа. Поперечина з темної сталі має плавний неглибокий вигин у бік клинка й заокруглені кінці. На інших ілюстраціях цю форму відтворюють з урахуванням ракурсу й масштабу меча.

## Два мечі Гнилого Сторожа

Гнилий Сторож має одноручний і дворучний мечі. [«Прикритий удар»](../../../../Cursed_Dungeon_Illustrated_Bestiary_and_Card_Catalog.md#intent-enemy_rotting_guard.intent.b) є еталоном пропорцій одноручного меча для «Удару Сторожа», «Бойової стійки» й «Подвійного удару». У [«Важкому замаху»](../../../../Cursed_Dungeon_Illustrated_Bestiary_and_Card_Catalog.md#intent-enemy_rotting_guard.intent.c) Сторож використовує окремий дворучний меч із довшим руків’ям. Пропорції кожного меча звіряють з його ілюстрацією.

## Художній огляд

Застосовано [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) і [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Переглянуто майстер, збільшення кисті й гарди, порівняння з попередньою версією та мініатюру.

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Стиль і світло | 9,3 | Приглушені сталеві відблиски й оливкова мла узгоджуються з рештою серії. |
| Композиція | 9,4 | Меч перетинає щит по діагоналі. Вістря лишається в межах рамки. |
| Анатомія | 9,3 | Видимі пальці огортають руків’я. Частина хвату закрита кистю. |
| Спорядження | 9,4 | Вісь клинка проходить через центр гарди та узгоджується з видимими частинами руків’я й навершям. |
| Перспектива | 9,3 | Збережено ракурс видимої частини круглого щита й перекриття мечем. |
| Технічна готовність | 9,5 | Підготовлено 480 × 400 без втрати пікселів під час перетворення в WebP. |

**QC — APPROVED WITH MINOR ISSUES.** Клинок у погодженій версії трохи вужчий, вістря зміщене ліворуч (CONFIRMED, MINOR). Повний контур щита, хват щита й частину меча під кістяною кистю закрито (UNVERIFIABLE). Зміни погоджені власником.

## Інтеграція

Збережено ідентифікатор ілюстрації, шлях і UID `uid://mkq216ppsup`. Сцена `RunScreen.tscn`, вузол `Interface/HUD/Intent/Picture`, та розділ «Наміри» в каталозі завантажують той самий WebP. Для перевірки використано d6 = 2 у бою з Гнилим Сторожем. Автоперевірка підтвердила 5 шкоди й 2 блоку та піксельний збіг імпортованої текстури з погодженим зразком. Пройшли 614 перевірок ProductionF, 622 перевірки RulesCatalog і 9 цільових перевірок Godot 4.7.2. У Forward+ додатково пройшло по 12 перевірок при 1280 × 720 і 1920 × 1080. Знято й переглянуто кадри бою та каталогу.

| Файл | SHA-256 |
|---|---|
| Попередній ігровий WebP | `cda9e25ffcfb45ca8bd5c716a93954d1c8606ec4366e8211c5821c1cdb4db2b0` |
| Погоджена текстура PNG | `5673e2c010bdf5e16334192565b364575ce7bc76fedfe7c91ff1d5a21ec0ce1a` |
| Ігровий WebP | `447037c2e7e12403396f62d7919b21bb8f6bfe22bf60914ee7a0d97058cbab2e` |

## Походження

OpenAI ImageGen, два локальні проходи з чинними артами як референсами. Для уточнення осі використано збільшення першого макета. Точна модель, seed та окрема ліцензія не повідомлені. Майстер PNG збережено поза ігровими ресурсами.

### Запит для гарди, навершя та клинка

```text
Use case: precise-object-edit for dark fantasy card art. Image 1 is “Guarded Strike” and is the ONLY painting to edit. Image 2 “Heavy Swing” is the same character's weapon design and a reference only for the straight sword, specific guard and pommel. Do not copy Image 2's pose, lighting, second hand or framing. Return one complete edge-to-edge landscape painting with Image 1's exact 480:400 aspect ratio and framing.

Correct just the sword in Image 1 and the immediate contact with the existing bony fist if strictly needed. The straight steel blade pointing down-left, its socket in the middle of the guard, the cylindrical leather-wrapped grip inside the clenched hand and the center of the pommel in the upper-right have ONE COMMON DEAD STRAIGHT LONG AXIS. Aim for a projected diagonal from the lower-left existing tip (roughly 4%, 83%) to the center of the pommel (roughly 92%, 50%). Put the middle of the guard and the visible handle segments on that very same line, such that a straightedge laid down the middle of the blade passes through the middle of the pommel. Draw both edges as straight clean tapering lines from the tang to the tip. The handle must remain visibly gripped by the existing skeletal fist, with the hand wrapping around it, no fingers bisecting the weapon. A little more dark leather wrap can be visible after the fist and before the round pommel, consistent with the long grip of the reference sword at a similar perspective.

Match the weapon design to Image 2. Use the SAME low-profile, gently bowed straight crossguard bar with simple blunt smoothly rounded ends and same weathered bronze-dark steel material. Its center is exactly where blade meets handle. The two quillons are only gently bent in the blade-handle plane; there are NO exaggerated crescent-shaped hooked wings or spiked tips. Use the SAME visibly spherical small dark bronze/steel pommel with subtle warm catchlight at the end of the grip. Do not produce a cap, disc, hollow ring, cylinder, bulb larger than the wrist, or faceted gem. Keep an understated worn look with realistic steel and no inscriptions.

Lock all other content to Image 1, especially the SAME large round shield with identical bronze rim, rivet locations, tilt, dark face, size and position, the dark red cloth over the shield, the armored sleeve, original skeletal hand posture and correct fingers, murky green mist, shadows and composition. Preserve overlap: sword in FRONT of the shield, and fingers in front of handle. No shift in the image framing, no extra weapons or hands, no action redesign, no extra effects, no text or UI.
```

### Запит для корекції осі

```text
Precise micro-edit of Image 1 only, existing fantasy card painting. Image 2 is just a zoomed diagnostic finding of the region, no grid or marks in the deliverable. Return Image 1's full original framing and aspect ratio. Preserve shield, sleeve, cloth, finger count and placement, blade, tip, rounded gentle crossguard, size and design of the spherical pommel and all lighting.

One issue only: the dark spherical pommel at the far right of the image is still a little BELOW the extension of the straight centerline of the blade. Keep its horizontal position. Lift the center of the sphere and the rightmost small piece of exposed leather-wrapped handle by approximately 1.5 percent of the entire canvas height (about 17 pixels for a 1145px-tall image, from roughly 49% to 47.5% down) so the imaginary line drawn exactly between the two blade edges from the bottom-left tip, through the middle of the guard and then through the fist, goes precisely through the middle of the sphere. The remaining visible portion of the grip must follow this same straight line. Do not move the fist or change its shape; the adjustment is mostly concealed behind it. Maintain the exact same round metal pommel, short collar, leather texture and shadows. No edits to blade, foreground shield, steel rivets, other art or outlines. No text or diagrams.
```
