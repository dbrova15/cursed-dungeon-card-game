# Сцена 08 «Ослаблення печатей». Павутиння

8 грудня 2026 року. Після перегляду редакції v003 автор попросив прибрати велике павутиння з лівого прольоту. [Виправлена редакція v004](cobwebs_v004.md) · [Кадр v003](cobwebs_v003.png) · [Павутиння зблизька](cobwebs_v003_detail.jpg) · [Майстер v003](cobwebs_v003_master.png)

Запилене павутиння тягнеться від виступу лівої колони до сусідньої опори. Під правим карнизом тонше павутиння губиться в тіні. Нитки провисають і місцями обриваються, а на кількох видно теплий відблиск.

## Художня перевірка

Переглянуто повний кадр, мініатюру 512 × 288 і збільшені місця кріплення. Манеру письма, світлотінь і читабельність перевірено за [художнім стандартом](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [стандартом художньої перевірки](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md).

| Критерій | Оцінка | Спостереження |
| --- | --- | --- |
| Матеріал і світло | 9/10 | На тлі темної ніші видно сірі з теплим відтінком нитки. У правій ніші нитки тонші й приглушені. |
| Кріплення й глибина | 9/10 | Павутиння кріпиться до видимих кам’яних виступів. Окремі нитки провисають і зникають у тіні. |
| Композиція | 9/10 | Кільце рун лишається центром уваги. Ліві нитки читаються при зменшенні, праві помітніші в повному кадрі. |

Рекомендація художньої перевірки — **APPROVED** для статичного кадру. Попіксельна перевірка майстрів підтвердила локальність двох правок і збіг усіх 14 786 пікселів різьблення восьми рун. Файл для погодження має профіль sRGB і пропорцію 16:9.

## Майстри та походження

Ретуш виконано вбудованим ImageGen за [погодженою редакцією зі зістареним каменем](aged_stone_v002_master.png). Два фрагменти суміщено з вихідним майстром за краями кладки. Інструмент не повідомив точну модель і seed.

| Матеріал | SHA-256 |
| --- | --- |
| Ретуш ImageGen | `5d110138f124474129bec8a7e28ad1918b0289e99486b40503cbec3a93b2147d` |
| Майстер | `793e5d1a160aa79753c0328aa0425907a37319d22192590c63c799c7c4596082` |
| Кадр для погодження | `02abd0476e2c05f60a6a3b432af114459059e01d50850ffd3eecc0768ca4ce10` |
| Збільшені фрагменти | `9269664614b4c329e4569d7632f44877f3210d0cfbae4313d85d4b1614c9fd24` |

<details>
<summary>Запит до ImageGen</summary>

Precise-object-edit. Add a small amount of old spider silk to the exact supplied oil painting, Cursed Dungeon prologue scene 08. Maintain the full existing 16:9 framing. The only new marks should be two carefully placed cobwebs, anchored to visible stone. Add one slightly larger asymmetric, partly broken dusty cobweb in the upper left dark recess beside the right edge of the nearest large left pillar, around 18–30 percent of the image width, 14–32 percent of its height. Stretch its main silk strands between two distinct nearby stone edges of that recess, with a few slack arcs becoming visible against the shadow. Put another smaller, older remnant across the corner under the upper right stone ledge where the gateway arch meets the right column, about 85–94 percent of the image width and 16–34 percent of its height. Keep both cobwebs clear of the door, runes and the two cracks.

The webs have restrained low-contrast warm-gray and ash-beige strands, broken attachment threads, several uneven sagging curves and gaps. Their visible strands respond to the existing dim light, with a couple of dusty accents and quiet lost edges in shadow. They should read as ancient neglected cobwebs in oil paint at full scene size, not mirrored ornaments, luminous strings, even geometric spiderweb icons, thick ropes or abundant white gauze. Preserve the exact entire central stone gate with eight engraved runes, all aging of the stone, architecture, existing moss, haze, black runoff, reflective floor, light and perspective. Do not add creatures, torches, effects, new cracks, circles, characters, text or borders. Return the same full scene.

</details>
