# Підгин плаща Вартового на двох картах кроку

22 грудня 2026 року · Codex · Art Direction та Art Quality Control v1.0

Власник погодив обидві виправлені ілюстрації для заміни у грі. **Рекомендація QC — APPROVED для обох карт.** Перевірено кадри в руці та каталозі, окремо для «Кроку Назад» також нагороду. Орієнтири — [портрет Вартового](../../../references/README.md#портрет-вартового) та [The Last Prayer](../../../references/master/The_Last_Prayer.png) для стилю і світла.

| Ілюстрація | Видима проблема до правки | Результат |
|---|---|---|
| [Вартовий Крок](../../../../../game/assets/art/catacombs/overgrown/guarded_step.webp) · 310 × 309 | MINOR, CONFIRMED. Над заднім чоботом зліва край був обтріпаний, звисав гострий клаптик. | Підгин плавно закруглюється й завертається в тінь. |
| [Крок Назад](../../../../../game/assets/art/catacombs/overgrown/step_back.webp) · 480 × 400 | MINOR, CONFIRMED. Праворуч від коліна були щербини й темна цятка. Наскрізний отвір не підтверджено. | Вирівняно край та прибрано цятку, збережено вигин тканини. |

| Критерій | Вартовий Крок /10 | Крок Назад /10 | Що перевірено |
|---|---:|---:|---|
| Стиль, ієрархія деталей | 9 | 9 | На першому плані залишився рух ніг. Колір підгину відповідає плащу. |
| Композиція й читабельність | 9 | 9 | Видно напрям кроку і край плаща в рамці карти. |
| Поза й перспектива | 9 | 9 | Збережено положення ніг, вигини колін і контакт стоп із підлогою. |
| Обладунок, тканина | 9 | 9 | Видимі пластини й великі складки збережені, край суцільний. |
| Світло й матеріали | 9 | 9 | Матова тканина в тіні відрізняється від відблисків на броні. |
| Технічна готовність | 10 | 10 | Оригінальні розміри та ідентифікатори, WebP без втрат. |

Огляд виконано в ігровій рамці, в оригінальному розмірі та на чотирикратному збільшенні країв. Нових дефектів не виявлено. Верх тіла й кріплення плаща поза кадром. Анімація, зброя та магічні ефекти не входять до цих статичних фрагментів.

## Перевірка в рушії

В окремій копії проєкту Godot 4.7.2 Forward+ перевірено імпорт і збіг RGB кожної текстури з погодженим WebP. Поза масками правок пікселі збігаються з версією `504c3d9`. На кожній роздільності (1280 × 720 і 1920 × 1080) пройшло 18 перевірок прив’язок, розмірів і кадрів. На програмному Vulkan-драйвері Godot повідомив про перетворення RGB8 на RGBA8. Кольорові канали не змінилися. Production F та «Правила й каталог» пройшли 614 і 622 перевірки відповідно.

## Походження

Використані ігрові ілюстрації з коміту `504c3d9`. Вбудований OpenAI ImageGen виправив по одному збільшеному фрагменту на карту. Модель і seed не вказані інструментом. Фрагменти суміщено з оригіналами в Godot за локальними масками. Сторонні ресурси не додано.

<details>
<summary>Запити до ImageGen в порядку карт</summary>

**Вартовий Крок**

```text
Use case: precise-object-edit. Image 1 is the ONLY edit target, an enlarged detail of an existing dark fantasy card painting. Restore only the bottom edge of this deep burgundy cloak in place. It sweeps from the upper right down to the lower left, draping over the dark slanted greave. Mend the entire ragged edge of the visible outer fold into one smooth, continuous narrow turned-under wool hem following its natural flowing undulation. Give the far-left lower corner a clean rounded folded return that curves back into shadow, eliminating the little dangling pointed torn scrap just above the bottom-left corner. No toothlike nicks, no gaps, fringe, notches, holes, contrasting trim, piping, embroidery, gold or bright stitching. Keep the fine hem very subtle and the SAME wine red as the fabric; the underside is in deep shadow. Lock exact existing large folds, volume, low-key warm shadows, softness, scale and tilt. Preserve the shadowed rear leg exactly where it is. Controlled painterly realism. Keep the existing very dark exposure, muted colors, brown background, composition, crop boundaries and aspect ratio 640:440. This is a tiny repair to one fabric edge. Return the same close-up only. No extra detail elsewhere, no zoom out, no text, no border.
```

**Крок Назад**

```text
Use case: precise-object-edit. Image 1 is the ONLY edit target, a 768:456 enlarged painting detail with antique knee armor at left and wine-red cloak streaming to the right. Restore ONE detail of this exact artwork: the damaged bottom hem of the flying cloth above and to the right of the knee. Turn the rough chipped edge into a smooth finished and continuous narrow folded-over hem in the SAME dark burgundy wool, with the little black pinhole in its middle fully mended. The muted lit edge runs from upper left diagonally down toward center then curves naturally over a deep shadowed underside at right. Follow the reference undulation and preserve its length and flowing silhouette, including a smoothly curved return at the right tip. No serrations, fraying or scraps, no holes, bright piping, decorative trim, gold, obvious stitches or added stripes. Keep the original broad folds, thickness, depth and weight, subdued low-key illumination and selective softness of controlled painterly realism. Keep the armor plates on the left, steel reflections, background, dark color values and exact framing unchanged. Make no new objects or extra details elsewhere. Return only this exact close-up, same aspect ratio, no text, no borders.
```

</details>
