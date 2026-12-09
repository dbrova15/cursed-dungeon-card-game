# Сцена 08 «Ослаблення печатей». Павутиння у двох місцях

8 грудня 2026 року автор повернув на правку павутину під карнизом. [Редакція v006](cobwebs_v006.md) · [Кадр v005](cobwebs_v005.png) · [Два фрагменти зблизька](cobwebs_v005_detail.jpg) · [Майстер v005](cobwebs_v005_master.png)

Автор обрав обидва місця на [попередній схемі](cobwebs_v004_locations.jpg). Під карнизом ліворуч від брами з’явилася трикутна павутина у тіні між кам’яними виступами. Біля підніжжя передньої колони кілька низьких ниток провисають до краю уламка.

## Художня перевірка

Оглянуто повний кадр, мініатюру 512 × 288 і збільшені місця кріплення. Розмір і контраст деталей звірено з [художнім стандартом](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [критеріями перевірки](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md).

| Критерій | Оцінка | Спостереження |
| --- | --- | --- |
| Кріплення | 9/10 | Верхні нитки тягнуться між виступами під карнизом. Нижні дуги з’єднують бік колони з краєм уламка. |
| Масштаб і світло | 9/10 | Теплі напівтони читаються на темному камені. У мініатюрі брама й різьба лишаються головним акцентом. |
| Локальність | 10/10 | Попіксельно підтверджено дві ділянки правки, збіг правого павутиння, вільного лівого прольоту й усіх 14 786 пікселів різьблення. |

Рекомендація художньої перевірки — **APPROVED** для статичного кадру. Тонкі нижні нитки найкраще видно у повному розмірі. PNG експорту має профіль sRGB.

## Вихідні матеріали

Вбудований ImageGen виконав ретуш за [майстром v004](cobwebs_v004_master.png) і схемою. Перенесено лише дві ділянки з нитками й плавним переходом біля кам’яних опор. Інструмент не надав моделі й seed.

| Матеріал | SHA-256 |
| --- | --- |
| Ретуш ImageGen | `d9e023766a3660d4727af3d34412f8afbf991bd80a712d541dc53e9e7f6ab71e` |
| Майстер v005 | `d7c3f1fbb02adbaec7a8b61143fe65a1af2c0973be62959f6b2d901902d3af54` |
| Кадр для погодження | `6660cbadebe51a01467cf8eae227ee94ea490a555ef781261369702245dc5b16` |
| Збільшені фрагменти | `46070f5db34adde0a17e8aedc1a2221e6520a983cf2ef3cc828153b7f0b02ed4` |

<details>
<summary>Запит до ImageGen</summary>

Precise object edit of a hand-painted dark-fantasy catacomb illustration. Image 1 is the complete, unmarked oil-painting canvas to edit. Image 2 is the same canvas with two pale dashed ellipses marked 1 and 2 to locate two tiny additions. Use the markers purely as directions; the final painting contains no graphic marks, arrows, numbers or text. Keep exactly the 16:9 framing of image 1.

At position 1, around original canvas pixel (792,315) on a 1672 by 941 canvas, paint a small low-contrast triangular cobweb within the marked shadowed recess between the adjacent projecting stone capitals immediately left of the doorway, tucked under their short ledges. Two or three anchored arcs and several thin broken cross strands. Keep the silk within a patch roughly 65–85 pixels wide by 38–55 pixels high at that canvas size, with separate contact points on the underside of each visible piece of stone. It is a corner detail, not a screen of silk over the open passage.

At position 2, around original canvas pixel (349,816), paint a different tiny ragged tangle almost at floor level in the narrow dark crevice between the base of the nearest left pillar and the first broken stone beside it. Attach clearly to the mossy pillar side and the near edge of that rubble piece. Just a few faint slack silk lines oriented across the narrow gap, no full circular lattice; a patch roughly 55–70 pixels wide by 24–35 pixels high at that canvas size. The two details should be discernible on a normal 1920 by 1080 screen. A little dusty warm-grey light on a couple of strands, soft lost edges in shadow, subdued relative to nearby stone, thin silk rather than ropes, no pure white or glow.

These two small painted cobwebs are the entire edit. Retain the exact existing small web at the right of the gate in Image 1, the unblocked left gallery and all its distant arches, eight carved runes, aged stone relief and erosion, perspective, moss, black runoff, ground fog, reflections and light. No webs elsewhere, no text, markings, border, spiders, new props or people, and no new stone cracks. Retain the exact controlled painterly realism and restrained oil brushwork of the source.

</details>
