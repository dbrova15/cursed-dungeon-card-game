# Кістяний Жрець — «Поширення волі» на застібці

**Фінальні ілюстрації. Власник затвердив портрет і всі три карти намірів 6 грудня 2026 року.**

Огляд від 6 грудня 2026 року. На внутрішній поверхні бронзової застібки старе око з розірваним кільцем замінено гравіюванням. Контурний ромб, внутрішній розлом і відгалуження відтворено зі спрощеного знака `images/10_nervat_after_simple.png` з авторського архіву [`pantheon_symbols_final.zip`](../../../references/pantheon_symbols_final.zip).

| Ілюстрація | Ігрова текстура | Змінено пікселів |
| --- | --- | ---: |
| Портрет | [enemy_seal_warden.webp](../../../../../game/assets/art/catacombs/overgrown/enemy_seal_warden.webp) | 1624 |
| Дотик гниття | [enemy_bone_priest_touch_of_rot.webp](../../../../../game/assets/art/catacombs/overgrown/enemy_bone_priest_touch_of_rot.webp) | 810 |
| Кістяний оберіг | [enemy_bone_priest_bone_ward.webp](../../../../../game/assets/art/catacombs/overgrown/enemy_bone_priest_bone_ward.webp) | 515 |
| Гнів Гнилого Бога | [enemy_bone_priest_wrath_of_the_rotting_god.webp](../../../../../game/assets/art/catacombs/overgrown/enemy_bone_priest_wrath_of_the_rotting_god.webp) | 412 |

ImageGen відновив чисту фактуру бронзи на пробі. У кожну ілюстрацію перенесено лише фактуру всередині маски застібки. Знак накладено окремо, з поправкою на ракурс і напрямок світла. Модель і seed інструмент не повідомив. Файли збережено у WebP без втрат у вихідних розмірах 310 × 310 та 480 × 400.

## Художня й технічна перевірка

| Критерій | Оцінка | Спостереження |
| --- | ---: | --- |
| Силует і читабельність | 8/10 | На портреті читається розгалужений силует. На малих картах намірів підтверджено локальне злиття найтонших штрихів, особливо у «Гніві Гнилого Бога». Це некритична особливість масштабу. |
| Матеріал, краї й освітлення | 9/10 | Теплі лінії гравіювання узгоджені з бронзою та приглушеним світлом. На збільшенні край вставки не виділяється. |
| Збереження ілюстрацій | 10/10 | Піксельне порівняння всіх чотирьох WebP підтвердило відсутність відмінностей за межами локальних ділянок гравіювання. Обід, мотузка, тканина, маска, кістки й туман збігаються з оригіналами. |
| Технічна готовність | 9/10 | На обох роздільностях і в обох фазах HUD показує штатний портрет і відповідну карту кожного наміру. |

Рекомендація [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md) — **APPROVED WITH MINOR ISSUES**. Бойовий HUD у Godot 4.7 .NET Forward Plus оглянуто при 1280 × 720 і 1920 × 1080. По 20 цільових перевірок на кожній роздільності та 300 перевірок MVP завершилися без помилок.

## Промпт підготовки бронзи

```text
Precise material inpainting for a small medieval dark-fantasy bronze clasp. Use the supplied close-up as the edit target. On the central flat bronze face of the oval clasp, remove only the entire raised eye and the two raised broken semicircle arcs around that eye. Rebuild the revealed face as gently worn dark aged bronze with subdued warm light from the upper left and subtle matte mottling. Preserve the outer raised oval rims, their thickness and proportions, surrounding rope and cloth, existing shadow, framing, and camera. Keep it blank, no engraving, eye, symbol, decorations, highlights shaped like lines, lettering or added objects. The blank aged bronze face will become a source texture for a separate engraved emblem.
```
