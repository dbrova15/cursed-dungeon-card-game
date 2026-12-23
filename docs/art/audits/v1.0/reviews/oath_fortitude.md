# «Клятва Стійкості» — «Залізний вузол» на кам’яній плиті

**Редакція від 6 грудня 2026 року. Затверджена власником.** На кам’яній плиті вирізьблено «Залізний вузол» Ардека.

На кам’яній плиті `oath_fortitude` попередню руну замінено вирізьбленим «Залізним вузлом» Ардека. Спрощену геометрію зі сплетеними ланками й порожнистим центральним ромбом відтворено з `images/02_ardek_simple.png` з авторського каталогу [`pantheon_symbols_final.zip`](../../../references/pantheon_symbols_final.zip). Такий самий знак виконано в металі на підвісці «Обітниці». [Пантеон богів](https://app.notion.com/p/42d0a9f1388881efb573c0e93a25d169) · [«Обітниця»](vow.md)

У [штатній текстурі 480 × 400](../../../../../game/assets/art/catacombs/overgrown/oath_fortitude.webp) фактуру старих борозен відновлено локально з проби ImageGen. Геометрію знака спроєктовано під ракурс плити. Теплі освітлені грані й тіні всередині борозен відтворюють заглиблення в камені. Модель і seed інструмент не повідомив. Текстуру збережено у WebP без втрат.

SHA-256 редакції WebP від 6 грудня 2026 року — `7033732897735a3fdab35dd700449d024ace55b0201e88929b83cb04925b8336`.

## Художня й технічна перевірка

| Критерій | Оцінка | Спостереження |
| --- | ---: | --- |
| Геометрія й читабельність | 9/10 | Ромбоподібний силует і розриви між ланками розрізняються на камені. |
| Матеріал і світло | 9/10 | Фактура каменю читається всередині різьблення. Тон фасок узгоджений із теплим світлом на плиті. |
| Локальність | 10/10 | Піксельні відмінності обмежено ділянками старого та нового знаків. Рукавиця, плащ, краї плити й тло збігаються з попереднім WebP. |

Рекомендація [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md) — **APPROVED**. У Godot Forward Plus оглянуто штатний слот `Oath` у бойовому HUD українською й англійською при 1280 × 720 і 1920 × 1080. По 14 цільових перевірок на кожній роздільності та 300 перевірок MVP пройшли без помилок.

## Промпт відновлення каменю

```text
Localized restoration donor for the supplied 6:5 Cursed Dungeon dark fantasy illustration. Remove only the huge engraved angular rune on the right half of the rectangular stone slab: both deep upright grooves, both crossed diagonal grooves, all their highlights and their shadows. Reconstruct the revealed stone as the same continuous blank rugged brown-gray stone with its existing diagional grain, subtle pitting, subdued candlelight and tonal gradient from the surrounding slab. Keep that area blank with no symbol, cuts, lines, letters, or new cracks or marks. Preserve the great armored gloved hand, red cloth, slab geometry, all borders and thickness, background, original crop, perspective, and lighting. This is a texture donor for a separate exact engraving, to be composited only inside local masks.
```

## Оновлення рукавиці від 22 грудня 2026 року

**Власник погодив новий варіант і дозволив заміну в грі.** Рука Вартового спирається на плиту в тій самій позі. На рукавиці видно окрему тильну пластину та суцільний захист кісточок із чотирма виступами. «Залізний вузол» Ардека зберіг геометрію й положення. Дрібна фактура каменю в новій редакції трохи різкіша.

Редагування виконано вбудованим OpenAI ImageGen. Джерелом композиції була попередня затверджена ілюстрація. Референси конструкції — [канонічна рукавиця](../../../references/approved/guardian_gauntlet.png) і [«Темна Рішучість»](dark_resolve.md). Вузький бриф редагування — відтворити дві жорсткі пластини, зберегти відкриту долоню, напрямок пальців, плиту, різьблення, плащ та тепле світло зліва. Точні модель і seed інструмент не повідомив.

Погоджений PNG зведено до штатних 480 × 400 і закодовано у WebP без втрат. SHA-256 поточної текстури — `90bc850b78041d55d17077a61b6c2aa7fb73e4f37099ef56c279d5e9c67d9f70`.

У Godot 4.7.2 Forward+ перевірено фактичну текстуру в слоті клятви та вкладці клятв у каталозі при 1280 × 720 і 1920 × 1080. Пікселі завантаженої текстури збіглися з погодженим WebP. Пройшли 30 цільових і 1 665 штатних перевірок MVP, Production F і каталогу. Під час завершення MVP та графічної перевірки рушій повідомив про невивільнені ресурси.
