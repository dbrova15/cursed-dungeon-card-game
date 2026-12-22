# lab_break_stance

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
