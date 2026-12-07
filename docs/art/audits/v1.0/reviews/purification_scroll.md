# «Сувій Очищення» — чорнильний «Промінь очищення»

**Фінальна ілюстрація. Затверджено власником 6 грудня 2026 року.** Затверджена версія містить знак Елтари, два бічні стовпчики та дві нижні групи по три ієрогліфи.

На пергаменті картки нагороди `purification_scroll` намальовано «Промінь очищення» Елтари, Богині Незгасного Світла й покровительки очищувальних ритуалів. Чорнильний контур відтворено зі спрощеного знака в авторському каталозі [`pantheon_symbols_final.zip`](../../../references/pantheon_symbols_final.zip) (`images/03_eltara_simple.png`). [Пантеон богів, §3.3](https://app.notion.com/p/42d0a9f1388881efb573c0e93a25d169) · [Ігрова текстура 480 × 400](../../../../../game/assets/art/catacombs/overgrown/purification_scroll.webp)

SHA-256 затвердженого WebP — `422b383420cc3ede4f99a45a07a382d7927eaa1d2316afbaa46805a64f8bf8f3`.

Знак збільшено на 20% за шириною й висотою відносно першого варіанта зі знаком Елтари. Шість рукописних ієрогліфів утворюють три рівновіддалені пари у двох стовпчиках на однаковій відстані від центра. Під кожним стовпчиком додано ще по три менші ієрогліфи. Три окремі руни зліва й унизу прибрано.

Для очищення ділянки ока й трьох окремих рун використано фактуру пергаменту з локальних проб ImageGen. Її тон підлаштовано під сусідню поверхню, а знак нанесено окремо, з видимим зерном паперу крізь чорнило. Бічні позначки відібрано з аркуша ImageGen, масштаб і насиченість чорнила налаштовано під ілюстрацію. Модель і seed інструмент не повідомив. Ілюстрацію збережено у WebP без втрат.

## Художня перевірка

| Критерій | Оцінка | Спостереження |
| --- | ---: | --- |
| Контур і читабельність | 9/10 | Бічні ієрогліфи утворюють два стовпчики, нижні позначки заповнюють поля по обидва боки від променя. Центральний знак лишається головним у композиції. |
| Матеріал і краї | 9/10 | Фактура пергаменту проступає крізь чорнильні штрихи. Ділянки трьох стертих рун відновлено під тон сусіднього пергаменту. |
| Локальність правки | 10/10 | Відносно версії з шістьма ієрогліфами пікселі змінилися лише в межах двох нижніх груп. Центральний знак, стовпчики та решта ілюстрації збігаються піксельно. |

Рекомендація [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md) — **APPROVED**. У Godot 4.7 .NET Forward Plus оглянуто картку в штатному вікні нагород українською й англійською при 1280 × 720 та 1920 × 1080. На кожній роздільності пройшло 12 цільових перевірок. MVP — 300 перевірок без помилок.

## Промпт підготовки пергаменту

```text
Targeted cleanup of the supplied 6:5 Cursed Dungeon parchment scroll illustration, viewed from directly above. Remove the entire large old dark eye design in the center of the scroll: all the raised stone-like dark eye, inner arcs, broken ring, branching cracks, little floating dark shard shapes at the upper right of the ring, and their contact shadow. Replace all those removed details only with continuous blank aged golden-brown parchment matching the surrounding paper grain, diffuse warm illumination and tonal transitions. Leave the reconstructed area empty, with no ink, new symbol, writing, fissures, specks that resemble glyphs or ornaments. Precisely preserve the three small brown ink runes separate from the eye (the left pointing angle on the left, the Y near the lower left, the outline diamond near the lower right), absolute position and shape of paper's ragged edges, rolled left edge, paper shape, framing, angle, background, and overall palette. The blank region will be used as a local source for a separate precisely drawn ink symbol. Keep same 6:5 aspect ratio and image boundaries as source.
```

## Промпт підготовки бічних знаків

```text
Create a clean scribal ink glyph specimen to composite into the margins of the supplied dark-fantasy scroll. The supplied scroll is style reference only, do not redraw it or use its central emblem or any of its three larger runes. Output only nine small distinct invented non-linguistic angular glyphs in a perfectly spaced 3-by-3 grid (three columns, three rows) on an even pure white background. Leave a wide clear gap between every glyph and a large margin around every cell. Each black glyph should be individually recognizable at tiny size: two to four joined or nearby calligraphic strokes per glyph, a little uneven, triangular wedge tips, stems, diagonal forks and occasional dots, subtle handmade variation. No recognizable Latin letters, no actual ancient writing systems, no religious symbols, no framing boxes, no template lines, no other content, no background texture. Design them as quiet little medieval fictional marginal marks, not logos or large majestic symbols. High black-white contrast. Square page.
```

## Промпт відновлення пергаменту під трьома рунами

```text
Localized parchment restoration in the first image, the full original game artwork. The second image is only an annotated placement reference. On the first image erase exactly the three large isolated old ink shapes that are inside red rectangles in the second image: the left-pointing angle just right of the rolled margin halfway down, the large forked Y near the lower left, and the large outlined diamond near the lower right. Reconstruct those exact three small areas as naturally continuous clean ochre parchment with matching worn fiber grain, soft original warm shading and edge darkness. Leave the little vertical columns of three glyphs and the large central sun ray emblem intact in this donor restoration. Keep parchment silhouette, margins, roll, stone, background, lighting, and framing from the first image. Red boxes are annotations only, omit them. Add no writing, ink, highlights, seams, borders, or arbitrary new imagery. This is a local clean texture donor for precise compositing. Preserve the 6:5 aspect ratio of the first image.
```
