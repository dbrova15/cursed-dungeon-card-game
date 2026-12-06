# «Забутий Щоденник» — чорнильне «Поширення волі»

**Фінальна ілюстрація. Затверджено власником 6 грудня 2026 року.** На лівій сторінці «Поширення волі» намальовано чорнилом.

- Дата огляду — 2026-12-06.
- Ігровий ресурс — [forgotten_diary.webp](../../../../../game/assets/art/catacombs/overgrown/forgotten_diary.webp), WebP 560 × 700 без втрат. Подія `forgotten_diary` показує цю текстуру у `RunDecisionPopup`.
- Бриф — замінити око з розірваним кільцем на лівій сторінці чорнильним зображенням «Поширення волі» у затвердженій геометрії. [Еталон контуру](../../../../../game/assets/art/sacred_symbols/nervat/fallen/nervat_fallen_clean.svg)
- Метод — вбудований ImageGen підготував чистий пергамент для ділянки старого малюнка. У фінальному композиті FFmpeg використав текстуру пергаменту лише всередині локальної маски. Чорнильні лінії відтворено з еталонного SVG через librsvg і накладено окремо. Модель і seed інструмент не повідомив.
- SHA-256 затвердженого WebP — `9a5102a42fb29f0e74ad341050ad994c36920cb8a3164e499084cddcb7ddf423`.

## Перевірка й приймання

| Критерій | Оцінка | Спостереження |
| --- | --- | --- |
| Читабельність і геометрія | 9/10 | Видно контурний ромб, зигзаг і чотири розгалужені фрагменти. Малюнок вкладається в поля лівої сторінки. |
| Матеріал і краї | 9/10 | Темно-коричневі лінії читаються як чорнило. Пергамент проступає між штрихами. |
| Збереження ілюстрації | 10/10 | Поза ділянкою малюнка пікселі збігаються з попереднім WebP. Окремо звірено написи, позначки на полях і всю праву сторінку. |
| Технічна готовність | 9/10 | Штатну прив’язку та вигляд події перевірено в Godot 4.7 .NET, Forward Plus, при 1280 × 720 і 1920 × 1080, у двох локалях. |

Огляд за [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Рекомендація QC — **APPROVED**. Цільові перевірки вікна події — 12 без помилок на кожній роздільності. MVP — 300 перевірок без помилок.

## Промпт підготовки пергаменту

```text
Precise inpainting on the supplied Cursed Dungeon card illustration. Use this image as the edit target. Erase only the large black ink drawing of an elongated horizontal eye and broken circular ring in the middle of the LEFT page of the open book. Erase its attached jagged rays, cracks, and the old diagram's fine hatching. Reconstruct that area as quiet blank warm tan parchment matched to the original page's exact paper tone, grain, age, gentle page curvature and candlelight. Preserve the existing handwritten annotations above and below, Roman numerals and guide marks at the right of the old diagram, the tiny sketch near the foot of the left page, the entire right page and its arch diagrams, book, quill, candle, table, framing and lighting. Do not add any new drawing, symbol, light, stroke, lettering or decoration in the cleared area. Keep the same image framing, layout and camera exactly. The blank area will receive a separate vector-based ink drawing afterward. Restrained realistic painterly illustration, full bleed.
```
