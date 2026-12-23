# lab_break_stance

## «Таранний удар» зі щитом на передньому плані · 23 грудня 2026 року

Власник погодив крупний план Вартового з виставленим уперед щитом. Оновлено [ілюстрацію карти](../../../../../game/assets/art/catacombs/overgrown/lab_break_stance.webp) за тим самим ідентифікатором `lab_break_stance`. На [«Рішучому Натиску»](../../../../../game/assets/art/catacombs/overgrown/lab_decisive_charge.webp) залишено широкий крок з мечем. Файл цієї карти не змінювався.

### Художня перевірка

Огляд Codex за [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) і [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Референси в порядку подання генератору — [попередній «Таранний удар»](../evidence/taran-intact-cloak.png), [портрет Вартового](../../../../../game/assets/art/Hero%20Portraits/guardian-full-length.png) і [латна рукавиця](../../../references/approved/guardian_gauntlet.png).

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Стиль і деталізація | 9,4 | Світло виділяє щит і шолом. Арки й свічки залишаються в тіні. |
| Композиція та силует | 9,5 | Щит на передньому плані виразно відрізняє цю атаку від «Рішучого Натиску». |
| Анатомія і взаємодія | 9,0 | Видно нахил корпусу, наплічник, лікоть і наруч. Ліва кисть закрита щитом. |
| Спорядження і тканина | 9,4 | Обід цілий. Чотири бронзові накладки сходяться до умбона. Ремінь не перетинає лицьову поверхню. Видимі краї плаща цілі. |
| Перспектива та рух | 9,2 | Обід скорочується в перспективі. Плащ відлітає за плечем. |
| Освітлення й матеріали | 9,6 | Бронзу, темне дерево, сталь і бордову тканину добре видно у світлі свічок. |
| Читабельність | 9,5 | Обід і центральний виступ видно у вікні 99 × 83 та на зменшеній карті під час підготовки. |

**Рекомендація QC — APPROVED.** На збільшенні й у розмірі карти блокувальних дефектів не виявлено. Не можна перевірити приховану кисть і кріплення щита, окремі сегменти затіненої правої рукавиці та стопи за межами кадру. Меч у кадрі відсутній.

### Інтеграція й перевірка у грі

Після імпорту в Godot 4.7.2 пікселі текстури збігаються з погодженим зразком 396 × 332. Параметри імпорту збережено. Чинні вартість 1 ЕН, 4 шкоди й Порушення стійки відображаються разом з ілюстрацією.

У Forward+ на віртуальному екрані при 1280 × 720 та 1920 × 1080 перевірено каталог, обидві атаки поруч у руці, підготовлену карту українською й англійською та відкриту нагороду. Номер лишається над рамкою. Пройшли 66 цільових перевірок і 1 236 штатних перевірок Production F та RulesCatalog.

### Походження

Вбудований OpenAI ImageGen. Точну модель, seed та окремі ліцензійні дані інструмент не повернув. Майстер зберігається окремо від ресурсів гри.

- Майстер `ramming-strike.png` 1369 × 1149 · SHA-256 `ccb67622dd1950df09d1a6e12b9c0542dcfa61cc04fa13c62906177932dab194`.
- Погоджений зразок `ramming-strike-396.png` 396 × 332 · SHA-256 `9c029311a4c692747bca225ec72a45342ce1bd21cb5b9f642f4065fcc429f4bf`.
- WebP без втрат 396 × 332 · SHA-256 `c41d98b607f708f0bbaee4e3e772328eb61c408fc08d3588c8b263cf299c8217`.

### Запит для ілюстрації

```text
Use case: identity-preserve. Edit Image 1 by repainting its composition for the single game illustration “Shield Bash”. Retain this specific Guardian, his shield, material language, world, candlelight, and burgundy cloth. Image 2 is the approved character portrait and exact construction reference for the helmet, shield and armor. Image 3 is the gauntlet construction reference only, if visible. Output one full-bleed landscape painting about 1.19:1 (same proportions as image 1, 1369 by 1149), no UI, no labels, no printed words, no border.

Make the viewer feel the WEIGHT of the shield lunging into them. A new close, low, dynamic three-quarter frontal camera at the height of the shield boss, punching forward toward camera and a little toward screen right. The foreshortened circular wooden shield on the Guardian's LEFT arm is the unmistakable protagonist of this image. Entire outer rim visible with breathing room. It dominates center-right, boss around 62% across and 54% down, about 59–62% of frame width and 75–80% of frame height, its outward face turned nearly toward the viewer, tilted just enough to show its heavy thickness and projection. Big smooth believable ellipse in perspective, not an oval shield. Dark radial wooden boards, broad worn bronze rim with spaced dome rivets, convex aged bronze central boss, and exactly four elegant pointed bronze fleur-de-lis arms radiating from it, like Image 2, foreshortened together on the same plane. Crisp warm rim-light on its leading edge, boss and emblem are the brightest shapes. Clean uninterrupted front; all gripping fingers, elbow and straps stay physically BEHIND the shield. No moss.

To its upper left the Guardian leans hard into that blow, head tucked down beside the raised rear rim, his closed domed helmet and narrow black horizontal eyeslit with four dark vertical visor slots clearly recognizable against shadow. His torso pitches forward along a strong diagonal, left shoulder drives into the shield from behind. Show the engraved dark steel right pauldron, burgundy neck folds, bronze brooch and the intact, sweeping mass of wine-red cloak streaming far back to the left in broad folds. One bent armored thigh and knee may enter at the bottom to show forward drive. Frame tight, a crop at thigh level. His right arm trails low behind him on the viewer's left and goes naturally out of frame, carrying his sword safely out of shot. No visible sword blade crossing the frame. Leave the helmet within the image. No posing upright, no full-length side view. This must read as a fast, offensive body-check even at a tiny 99 by 83 pixel size, never a static shield display. Motion comes from the compressed posture, cape and perspective, no graphic motion lines. Metal plates must be hard and rigid, only articulated at seams. The back-of-hand plate and single scalloped knuckle plate are separate rigid pieces if visible.

Match the warm, quiet painterly realism of the supplied game art. Medieval catacomb arches in deep umber shadow, just a few subdued amber candles in the distance, restrained light on the helmet, subtle reflected candlelight across the ivory-bronze raised cross. Natural shadows under layered armor and shield. Warm bronze against charcoal steel, almost black wood, muted oxblood cloak. Selective detail, broad shadow masses and clean painterly edges. No new symbols or decorations, no torn cloth or fraying, no neon, no magic, no sparks, no blood, no other figures, no repeated equipment, no protruding metal spikes, no exaggerated HDR or artificial sharpening. This is one image, no comparison layout.
```

## «Таранний удар» · 22 грудня 2026 року

Власник погодив [ілюстрацію з відновленими краями тканини](../evidence/taran-intact-cloak.png). Виправлено лише плащ і поли під латами. За зразок підгину взято [«Стриманий Крок»](../evidence/restrained-step-gauntlet.png). Вихідна поза, ракурс, світло й спорядження Вартового збережені.

| Критерій | Оцінка з 10 | Перевірка за Art Direction та Art Quality Control v1.0 |
|---|---:|---|
| Стиль і деталізація | 9,6 | Акцент на обладунках. Тло має нижчий контраст. |
| Композиція та читабельність | 9,6 | Лівий край плаща, щит, шолом, обидві стопи та вістря залишилися в кадрі. |
| Анатомія і хват | 9,5 | Положення руки, кисті й опорної ноги збережені. Дальня кисть за щитом прихована. |
| Конструкція | 9,6 | Клинок проходить перед полами. Вісь меча та ракурс щита збережено. |
| Тканина | 9,5 | Широкі складки відхиляються ліворуч. Підгорнуті краї без вирізів. |
| Перспектива | 9,5 | Арки й підлога зберегли вихідну перспективу. |
| Матеріали і світло | 9,8 | Матову бордову тканину видно на тлі теплих відблисків на латах. Нових ефектів немає. |
| Технічна готовність | 10 | Статична ілюстрація. Перевірено імпорт та показ у грі. |

**Рекомендація QC — APPROVED.** Підтверджені розриви позаду руки, над заднім коліном і між ногами виправлено. На збільшенні перевірено обидва шари під мечем. За межами маски відновлення повнорозмірний PNG піксельно збігається з вихідною ілюстрацією. Конструкцію кріплення за щитом оцінити неможливо.

### Інтеграція й перевірка

[Ресурс карти](../../../../../game/assets/art/catacombs/overgrown/lab_break_stance.webp) має попередній розмір 396 × 332. Погоджений PNG 1369 × 1149 зменшено фільтром Lanczos та збережено у WebP без втрат. Шлях, UID, параметри імпорту, ціна та ефект карти збережені.

Після чистого імпорту у тимчасовій копії проєкту Godot 4.7.2 успішно завершилися 614 перевірок Production F і 622 перевірки правил та каталогу. На обох роздільностях 1280 × 720 і 1920 × 1080 перевірено відображення в руці, нагородах і каталозі. Скрізь використано той самий ресурс. RGB у вузлі `Picture` збігається зі зменшеним оригіналом.

При першому закритті тестової сцени залишилися два ресурси. Після завершення відтворення звуків і вивільнення посилань у тимчасовому сценарії обидва запуски завершилися без витоків. Пройшли по 10 перевірок у Forward+ на llvmpipe. Повідомлення про перетворення RGB8 у RGBA8 стосується програмного рендерера.

### Походження

OpenAI ImageGen, локальне відновлення двох ділянок із перенесенням на оригінал у Godot. Усі референси з проєкту. Модель, seed та окремі ліцензійні умови не повідомлені.

SHA-256 погодженого PNG — `c411da940c3d3f73447b79a43371e3b9979b6d6fbcf1c53661ce7a4076a1dfbd`.

SHA-256 WebP — `08050908e9ceb80c4ed76e6796dfcd1411445c3ce38c66664aeee93be920f5e8`.

<details>
<summary>Промпт корекції</summary>

```text
Use case: precise-object-edit. This is a conservation retouch of IMAGE 1 for a game card. Return the same single full illustration, same 1369 by 1149 landscape canvas, exact scale, crop and registration. Absolutely everything in image 1 is already approved except the torn edges of the burgundy wool. Repair ONLY the ripped fabric in two areas. Treat every pixel outside this small textile repair as locked. Image 2 is a material swatch from the same character for the exact rolled hem and heavy fabric, not a guide to pose or dimensions. Image 3 is just an identity constraint for the existing two rigid gauntlet plates, which are locked to the position and design already in image 1.

1. On the left of image 1, the large deep wine-red cloak streams out BEHIND the sword arm and backward leg. Mend the three tattered scallops of cloth (leftmost quarter of the frame from 30 to 73 percent in height). Restore them into one intact broad heavy cape billowing back toward the left in two or three broad, weighty waves, following the trajectories, deep undersides and almost the exact outline of the original folds, preserving their strong windblown gesture. Smooth continuous fabric with a modest curved turned hem in the SAME dark oxblood cloth. Let the hem turn and roll with the undulations. Retain its length, keeping the entire left edge within the picture with a small strip of background still visible at left. Do not leave a single tattered point below or behind the folds.
2. Separately restore the whole ragged bottom edge of the burgundy tunic UNDER the segmented waist armor, between the legs and behind the diagonal sword blade. Fill the missing bits, following the direction of the already painted folds down and left from the belt. Give this panel and the darker layer just behind it soft, continuous, finished curved hems of approximately the original length. Repair the small fragments above the trailing knee and below the leading thigh too. Keep air and floor between the legs. The blade and both legs are foreground objects, these must stay completely unobstructed with identical contours. No garment tears, triangular cutouts, holes, ragged spikes, shredded tatters, fraying, dangling scraps, fringe, embroidery, extra strips, contrasting edging or bright trim anywhere. Match the existing low-key deep, matte brown-burgundy values, with a little muted warm reflected light touching the ridges, soft woven texture as in the second image. No satin or scarlet.

Preserve the existing painting and every other detail pixel for pixel. No changes to pose, body, silhouette of armor, head, domed helmet, clasp, hand, forearm, gauntlet (the dorsal and knuckle plates remain two rigid pieces), sword grip, straight blade and hilt axis, tip, crossguard, shield and its entire rim, shield emblem, feet, architecture, candlelight, floor, color grading, or camera. Keep the painterly realism and selective focus of the first image. One full scene only. No UI, no writing, no before and after layout.
```

</details>
