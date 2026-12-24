# «Важкий замах» · Гнилий Сторож

23 грудня 2026 року власник погодив правий макет у порівнянні двох варіантів. Кінці гарди мають неглибокий вигин у бік клинка за формою [«Прикритого удару»](enemy_rotting_guard_guarded_strike_slime.md#еталон-гарди-гнилого-сторожа). Довге руків’я та хват обома руками відповідають [канону окремого дворучного меча](enemy_rotting_guard_guarded_strike_slime.md#два-мечі-гнилого-сторожа).

## Художній огляд

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Геометрія зброї | 9,2 | Кінці гарди заокруглені, вигин спрямований до вістря. Збережено діагональ і повний силует клинка. |
| Анатомія і хват | 9,1 | Обидві кисті охоплюють руків’я з видимим проміжком між ними. Частини під пальцями закриті. |
| Стиль і композиція | 9,0 | Збережено позу, кадрування, темну сталь і бордову тканину. На збільшенні фактура й відблиски локально відрізняються від попереднього кадру. |

**Рекомендація QC — APPROVED WITH MINOR ISSUES.** Власник погодив саме цей макет.

## Інтеграція

Збережено шлях `game/assets/art/catacombs/overgrown/enemy_rotting_guard_heavy_swing_straight.webp`, UID `uid://by1pl8opnqvw5` і розмір 480 × 400. Пікселі затвердженого PNG після зменшення збережено у WebP без втрат. SHA-256 нового файлу — `f3e2e1eb2fcd02b4e6cded24778702a922ea536c8fb260f794117e050fb79bcf`. Локальна архівна копія побайтово збігається з [попереднім WebP в історії Git](https://github.com/dbrova15/cursed-dungeon-card-game/blob/504c3d9d8a3f9482e8df4784ba5f382a56ec736e/game/assets/art/catacombs/overgrown/enemy_rotting_guard_heavy_swing_straight.webp).

Godot 4.7.2. Пройшло 614 перевірок Production F, 622 перевірки правил і каталогу та 8 цільових перевірок. За наміром Гнилого Сторожа на грані 3 одна текстура відображається в каталозі й у `Interface/HUD/Intent/Picture` сцени `game/RunScreen.tscn`. Текстура в грі піксельно збігається з підготовленим PNG. Перевірено один удар на 12 шкоди. Пісочниця обмежила відкриття локальних сокетів редактора, текстура переімпортувалася.

У Forward+ пройшло по 11 перевірок при 1280 × 720 і 1920 × 1080. Переглянуто запис каталогу й кадр карти в бою в обох роздільностях. Після перевірок на 1280 × 720 Godot повідомив про невивільнені ресурси під час виходу. Прогін на 1920 × 1080 завершився без такого повідомлення.

## Походження та запит

OpenAI ImageGen, локальна правка попередньої ілюстрації. Як референс використано затверджений «Прикритий удар» і геометричну розмітку. Оригінал погодженого макета — PNG 1374 × 1145 із SHA-256 `4887da95408bc0c41f9205e9cec4d942d4730bea41726a478190d9d0050cf6b5`. Модель, seed та окрему ліцензію інструмент не повідомив.

```text
Use case: precise-object-edit, local repainting for an existing painterly dark-fantasy game card. Image 1 is the exact full landscape edit target, “Важкий замах”. Image 2 is the approved canonical sword on “Guarded Strike”, use only its crossguard as the model: a single low-profile dark patinated steel bar, shallow continuous curve, gently blade-ward bow at both ends, rounded blunt caps, visible substance and no hooks, balls, spikes or ornament. Image 3 is the geometrical annotation on Image 1; its orange stroke is the new silhouette and the dotted line is the blade axis. Draw none of the marks. Return the exact entire frame of Image 1, not a zoom. Repaint only the crossguard around the junction of the long upward-left blade and the upper skeletal hand, near (27%,61%). Refit the canon crossguard to this exact view and scale, matching the orange guide. The old bar bends the opposite way. Erase the existing arch-shaped guard completely. With the blade mentally vertical point-up, the new bar is a shallow U open UP (toward the point); in the actual image it sits diagonally from lower left to upper right, and the orange diagram precisely indicates both endpoints. Keep both skeletal hands and all fingers exactly as in Image 1, including the gap between their grips. Keep the same grip, pommel, blades, hands, visible fingers, anatomy, figure and armor, shield if present, cloth, setting, atmosphere, motions, colors, lighting, and composition. Keep the shaft and blade centered at their current junction. No new objects, text, UI, symbols or decorations.
```
