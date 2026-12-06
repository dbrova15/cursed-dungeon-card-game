# «Скверна» — «Поширення волі»

**Фінальна ілюстрація. Затверджено власником 6 грудня 2026 року.** Увесь знак «Поширення волі» утворений зеленим туманом Скверни.

- Дата огляду — 2026-12-06.
- Ресурс — [corruption.webp](../../../../../game/assets/art/catacombs/overgrown/corruption.webp), RGB WebP 480 × 400 без втрат. ID картки — `corruption`. Ілюстрація завантажується через `CatacombArt` у `CardView/Picture`.
- SHA-256 затвердженого WebP — `176eb655ce54dc254d1ac57d09606d516a63824e84394fae7fac233b943fa36e`.
- Бриф — показати знак Нервата, повністю утворений зеленим туманом Скверни. [Кольоровий SVG «Поширення волі»](../../../../../game/assets/art/sacred_symbols/nervat/fallen/nervat_fallen_colored.svg) задає форму ромба, розлому, чотирьох фрагментів і гілок.
- Метод — вбудований ImageGen спершу прибрав із фону мотив ока й розірваного кільця. Для точного силуету еталонний SVG відрендерено через librsvg і накладено у FFmpeg. За цією композицією ImageGen перетворив знак на оливковий туман з м’якими краями й варіаціями густини. Фінальний PNG зменшено у FFmpeg до 480 × 400 зі збереженням пропорцій. Модель і seed інструмент не повідомив.
- Огляд — ілюстрація у вихідному розмірі, мініатюра в руці та фактичні кадри Godot 4.7 .NET у Forward Plus. Стандарт — [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md).

## Оцінки

| Критерій | Бал із 10 | Спостереження |
| --- | --- | --- |
| Стиль, матеріали, світло й занепад | 9 | Контури провисають і розсіюються як туман. Найгустіша імла в ромбі, дальні арки й підлога залишаються приглушеними. |
| Ієрархія деталей і композиція | 9 | Чотири фрагменти обрамляють центральний контурний ромб, гілки виходять від нього назовні. Проміжки між фрагментами читаються. |
| Читабельність у грі | 8 | Ромб і загальний силует читаються у 1280 × 720 та 1920 × 1080. У затемненій руці найтонші відростки й частина зигзага слабшають. |
| Технічна готовність | 9 | WebP піксельно збігається з підготовленим PNG. Перевірено прив’язку, розмір і кадрування в Godot. |
| Анатомія та анімація | N/A | Статична ілюстрація без персонажів. |

## Знахідки та результат

- **MINOR · CONFIRMED.** У затемненій бойовій руці при 1280 × 720 дрібні відгалуження та частина внутрішнього зигзага губляться в тумані. Контурний ромб і чотири зовнішні фрагменти залишаються впізнаваними.
- **QC — APPROVED WITH MINOR ISSUES.** Зберегти відкриту середину ромба, напрямок гілок і різну густину туману.
- **Рішення власника.** Туманне виконання «Поширення волі» затверджено як фінальну ілюстрацію картки «Скверна».
- У Forward Plus із програмним Vulkan перевірено 24 умови на кожній роздільності. Оглянуто вибір початкової руки та бойову руку, український «Скверна» й англійський «Blight». MVP — 300 перевірок без помилок.

## Промпт правки фону

```text
Precise object removal for a medieval dark fantasy deckbuilder card illustration. Image 1 is the only edit target. Remove the entire distinct glowing green eye, its dark slit pupil, and the curling broken circular ring behind it from the upper and middle part of this image. Reconstruct the cleared area as low-contrast deep olive-black air with only very faint, diffuse natural mist. Preserve the stone doorway edges, camera, floor, framing, architectural silhouettes, murky original painterly style, and especially the lower bank of green ground fog. The upper central background will later receive the game's exact approved emblem as a separate composite. Keep that center subdued and quiet. No new subject, shape, rune, medallion, abstract eye, vertical slit, letters, borders, bright ribbons or ring. Keep the same 6:5 framing as closely as possible, avoid zooming or stretching. Full bleed artwork.
```

## Промпт туманного знака

```text
Precise material edit of this 6:5 medieval dark fantasy card artwork. Use the attached artwork as the sole reference and edit target. Change ONLY the central emblem’s material: every part of the current emblem including the central tall hollow diamond, its zigzag, the four separate outline triangles and the four branching tendrils must be made entirely of softly luminous muted olive-green drifting fog. Strictly follow the supplied emblem’s original line paths, proportions and positions; its clear negative spaces, hollow diamond and zigzag must survive at a tiny card size. Let fine smoke billow and dissolve slightly off the contours, keep the denser broad bands of fog legible even at thumbnail scale. The diamond is the brightest natural olive-green mist, and the outer details are slightly less bright. Remove all metal, gold, bronze, glyph bevels and solid surfaces from the emblem. It should look like atmospheric fog temporarily gathering into the exact existing sigil, with subtle density variation, soft dissipating edges and an interplay of dark recesses and pale moss green. Keep the scene framing, dark stone arches and ground fog in their original positions; no new symbol, no eye motif, no ring, no waterfall of fog, no particles, no neon electrical lines, no writing, no borders. Full bleed, restrained painterly realism.
```
