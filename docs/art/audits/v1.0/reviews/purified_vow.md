# «Очищений Обіт» — «Промінь очищення» на плиті

**Фінальна ілюстрація. Затверджено власником 6 грудня 2026 року.** На кам’яній плиті вирізьблено «Промінь очищення» Елтари.

У розділі 7 пантеону Елтару запропоновано покровителькою «Очищеного Обіту» й «Сувою Очищення». Ардек опікується священними обітницями, зокрема в таблиці його пов’язано з картою «Обітниця». Для «Очищеного Обіту» використано знак Елтари як покровительки очищувальних ритуалів. У правилах v11.1 ця одноразова нагорода коштує 3 HP і дозволяє вилучити будь-яку одну карту, включно зі Скверною. [Пантеон богів](https://app.notion.com/p/42d0a9f1388881efb573c0e93a25d169) · [Правила v11.1](https://app.notion.com/p/42e0a9f1388881c68180c60206162490)

У [штатній ілюстрації 480 × 400](../../../../../game/assets/art/catacombs/overgrown/purified_vow.webp) старе око з розірваним кільцем замінено на вирізьблений у камені «Промінь очищення». Для геометрії використано `images/03_eltara_simple.png` з авторського каталогу [`pantheon_symbols_final.zip`](../../../references/pantheon_symbols_final.zip). Контур спроєктовано під ракурс плити й підлаштовано світлотінь граней під світло свічки.

Для заміни різьблення використано фактуру з локальної проби ImageGen і маску, що зберігає наявне коріння поверх каменю. Модель і seed інструмент не повідомив. Текстуру збережено у WebP без втрат.

SHA-256 затвердженого WebP — `6074fd3f6ce4083cdfef6e330f76cf2e0a5468e6f6e8e3ed8e1156e70ee189e1`.

## Художня й технічна перевірка

| Критерій | Оцінка | Спостереження |
| --- | ---: | --- |
| Геометрія й читабельність | 9/10 | Сонячний диск, парні дуги й довгий промінь читаються в ракурсі плити. |
| Матеріал і світло | 9/10 | Заглиблення зберігають фактуру каменю, а теплі грані підхоплюють світло свічки. |
| Локальність | 10/10 | Поза маскою різьблення пікселі збігаються з попереднім WebP. Зокрема звірено руку, краплю крові, свічку й тло. |

Рекомендація [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md) — **APPROVED**. Картку оглянуто в штатному вікні нагород у Godot 4.7 .NET Forward Plus, українською й англійською при 1280 × 720 та 1920 × 1080. На кожній роздільності пройшло 12 цільових перевірок. MVP — 300 перевірок без помилок.

## Промпт підготовки каменю

```text
Precise inpainting donor for the attached 6:5 medieval dark-fantasy game illustration. Remove only the huge man-made stone carving of a horizontal eye with its central vertical slit and both raised curved arcs of the broken circular ring around it, from the tilted oval top of the round stone ritual slab. Reconstruct only the removed carving as gently worn, flat dark gray-brown stone consistent with the rock immediately beside it, with faint existing moss, believable soft candlelight from upper left and quiet matte texture. Make the slab face blank in the former carving's area, with no replacement symbol, no extra decoration, no cuts, text, or holes. Preserve the stone slab's oval outline, thickness, chipped edge, angle and position. Keep the existing winding natural roots that curl in from the upper-left outside the carved arcs, continue around the left edge, and trail down the bottom of the slab, as well as the ivy leaves, light, hand, hovering red blood droplet, masonry, candle, backdrop and framing. Retain composition and 6:5 crop. The restored stone will be used only inside a local composite mask before adding a separate custom engraved emblem.
```
