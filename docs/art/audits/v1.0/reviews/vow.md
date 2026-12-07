# «Обітниця» — «Залізний вузол» Ардека

**Фінальна ілюстрація. Затверджено власником 6 грудня 2026 року.** На підвісці зображено «Залізний вузол» Ардека.

На підвісці картки `vow` попередню латунну руну замінено на «Залізний вузол» Ардека, покровителя священних обітниць. Відтворено спрощену геометрію авторського каталогу пантеону (`images/02_ardek_simple.png` з [`pantheon_symbols_final.zip`](../../../references/pantheon_symbols_final.zip)), зокрема порожнистий центральний ромб і розриви між переплетеними ланками. [Пантеон богів](https://app.notion.com/p/42d0a9f1388881efb573c0e93a25d169)

У [ігровій текстурі 396 × 332](../../../../../game/assets/art/catacombs/card_faces/vow.webp) фактуру під попередньою руною відновлено локально з проби ImageGen. Вузол нанесено окремо як теплий металевий рельєф із тінню на зістареній поверхні. Модель і seed інструмент не повідомив. WebP збережено без втрат.

SHA-256 затвердженого WebP — `e9a21d561056daec5adfc7ffe19cd26ae963c67300cdab795b538396b5d108a5`.

## Художня й технічна перевірка

| Критерій | Оцінка | Спостереження |
| --- | ---: | --- |
| Геометрія й читабельність | 9/10 | На підвісці видно ромбоподібний силует вузла й розриви між ланками. |
| Матеріал і світло | 9/10 | Теплі грані й тінь узгоджено з ободом і освітленням підвіски. |
| Локальність | 10/10 | Піксельні відмінності обмежені внутрішньою поверхнею підвіски. Обід, кільце, мотузка, рукавиця, плащ і тло збігаються з попереднім WebP. |

Рекомендація [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md) — **APPROVED**. У Godot Forward Plus перевірено картку в руці українською й англійською при 1280 × 720 та 1920 × 1080. У слоті «Клятва Стійкості» перевірено окрему штатну текстуру `oath_fortitude.webp`. На кожній роздільності пройшло 14 цільових перевірок. MVP — 300 перевірок без помилок.

## Промпт відновлення металу

```text
Precision local cleanup donor for the supplied dark fantasy pendant closeup. Erase exactly the central raised gold rune comprised of two upright strokes and two crossed diagonal strokes. Reconstruct that small area as the same dark aged charcoal-brown metal of the pendant face around it. Continue the fine worn hammered-metal grain and subdued warm light smoothly. Remove any shadow from the erased rune. The face should be blank, without any imprint, crest, new carving, glare, text, or decoration. Preserve the scalloped bronze rim, oval suspension ring, rope, background, framing, perspective and lighting completely. Keep the same nearly square crop, with the pendant in the same position. This is only a donor texture for a separate exact emblem in a later composite.
```
