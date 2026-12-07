# «Знак Витримки» — «Залізний вузол» на амулеті

**Фінальна ілюстрація. Затверджено власником 6 грудня 2026 року.** На амулеті зображено «Залізний вузол» Ардека.

На амулеті нагороди `endurance_mark` попередній символ замінено на «Залізний вузол» Ардека. Контур відтворено зі спрощеного еталона `images/02_ardek_simple.png` з авторського каталогу [`pantheon_symbols_final.zip`](../../../references/pantheon_symbols_final.zip) і узгоджено з ракурсом амулета. Цей самий знак використано на підвісці «Обітниці» й на кам’яній плиті «Клятви Стійкості». [Пантеон богів](https://app.notion.com/p/42d0a9f1388881efb573c0e93a25d169) · [«Обітниця»](vow.md) · [«Клятва Стійкості»](oath_fortitude.md)

У [штатній ігровій текстурі 480 × 400](../../../../../game/assets/art/catacombs/overgrown/endurance_mark.webp) фактуру під старим символом відновлено локально з проби ImageGen. Вузол нанесено окремо як металевий рельєф зі світлими фасками та холодним відблиском з боку клинка. Модель і seed інструмент не повідомив. Текстуру збережено у WebP без втрат.

SHA-256 затвердженого WebP — `3c05db7b634e1af97bf3bfe3a64a28feeb1d84af15b7af8d5a0304ed77c40bad`.

## Художня й технічна перевірка

| Критерій | Оцінка | Спостереження |
| --- | ---: | --- |
| Геометрія й читабельність | 9/10 | Читаються загальний ромбоподібний силует, переплетені ланки та центральний порожнистий ромб. |
| Матеріал і світло | 9/10 | Рельєф узгоджено з фактурою амулета. На лівих гранях видно відбите світло спалаху. |
| Локальність | 10/10 | Правка обмежена ділянкою символу. Поза нею пікселі збігаються з попереднім WebP. Вістря клинка та ядро синього спалаху звірено окремо. |

Рекомендація [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md) — **APPROVED**. У Godot Forward Plus оглянуто картку у штатному вікні нагород українською й англійською при 1280 × 720 та 1920 × 1080. На кожній роздільності пройшло 12 цільових перевірок. MVP — 300 перевірок без помилок.

## Промпт відновлення металу

```text
Localized restoration donor on the attached 6:5 dark-fantasy game illustration. Remove ONLY the raised angular gold arrow-shaped insignia on the face of the shield-shaped amulet, including all its vertical and branch strokes and their cast shadows. Fill the area with continuous blank pitted dark blue-gray iron matching the existing amulet face, with subtle bronze wear specks and the original soft warm lighting. The cold blue light must stay in the same location from the sword tip at the left. Preserve the diagonal sword blade and its exact sharp pointed tip, the bright blue impact flare at that tip, the shield-shaped amulet's bronze border, suspension ring, rope, background, whole frame and crop. No new motif, hole, lettering or scratches shaped like symbols. Output the same 6:5 framing. Only the local blank iron texture will be used for a subsequent accurate relief emblem.
```
