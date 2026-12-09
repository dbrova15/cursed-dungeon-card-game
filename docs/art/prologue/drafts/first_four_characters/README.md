# Персонажі перших чотирьох сцен

8 грудня 2026 року автор погодив редакції сцен 02–04. Кадр «Золотої доби» слугує точкою відліку для порівняння. [Порівняти чотири кадри](comparison.jpg) · [Оновлений PDF](../../Cursed_Dungeon_Prologue_v2.1.pdf)

| Сцена | Зміни | Файли |
| --- | --- | --- |
| 02 «Тиша» | Ближчий мисливець має коротке рудувате волосся, підстрижену бороду, темно-зелену накидку й сірий одяг. Дальній іде в м’якій шапці та цегляно-коричневій свиті. | [Кадр](../../illustrations/prologue_02_silence.png) · [Майстер](prologue_02_silence_v002_master.png) |
| 03 «Голод і хвороба» | Біля корови схилилася старша селянка зі світлою сивиною, зібраним на потилиці волоссям, сіро-синьою сукнею й охристим фартухом. | [Кадр](../../illustrations/prologue_03_famine_and_disease.png) · [Майстер](prologue_03_famine_and_disease_v003_master.png) |
| 04 «Спотворення людей» | Заражений має запалі скроні й сиву щетину, чоловік поруч гладко виголений і вдягнений у вохристу туніку. У жінки чорне зібране волосся, бордова накидка й темна сіро-зелена спідниця. | [Кадр](../../illustrations/prologue_04_human_corruption.png) · [Майстер](prologue_04_human_corruption_v002_master.png) |

## Художня перевірка

Оглянуто всі чотири кадри поруч, сцени 02–04 у повному розмірі та п’ять збільшених фрагментів. Форми одягу, краї тканини та спосіб моделювання облич звірено із [художнім стандартом](../../../Cursed_Dungeon_Art_Direction_v1.0.md) і [критеріями перевірки](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md).

| Критерій | Оцінка | Спостереження |
| --- | --- | --- |
| Індивідуальність і читабельність | 9/10 | Вік, форма облич, зачіски й великі кольорові площини одягу розрізняють людей між сценами. Двоє мисливців читаються окремо навіть у мініатюрі завдяки накидці та шапці. |
| Поза, руки й сюжетні деталі | 9/10 | Ближчий мисливець прислухається з опущеним луком. Рука селянки лежить на чолі корови. У 04 переляк свідків і чорний слиз на руці зараженого читаються в тих самих місцях. |
| Стиль, матеріали та освітлення | 9/10 | Вага вовни, закоти рукавів і краї спідниць читаються у великих складках. Світло й відтінки одягу узгоджено з лісом, полем і сільською вулицею. |
| Композиція та простір | 9/10 | Після локального суміщення з майстрами збігаються орієнтири лісу, садиба та середня опора навісу. Дальній план зберігає м’які краї. |

Рекомендація художньої перевірки — **APPROVED** для статичних кадрів. Риси дальнього мисливця частково приховані ракурсом. Його відмінності видно за головним убором, волоссям і кроєм свити. Три погоджені редакції увійшли до основної серії, оглядового аркуша та PDF.

## Майстри та походження

Локальні живописні правки виконано вбудованим ImageGen. Вхідні зображення — [погоджений майстер 02](../../source/02_forest_finish.png), [погоджений майстер 03](../scene_03/famine_and_disease_v002_master.png), [погоджений майстер 04](../../source/04_village_finish.png) та [«Золота доба» як зразок письма](../../concepts/scene_01/a.png). Модель і seed інструмент не повідомив.

Фрагменти суміщено з вихідними майстрами 1672 × 941. Попіксельно перевірено збіг поза контурами правок, зокрема ніг ближнього мисливця, ділянки з відром і тулубом корови, пальців зараженого та центральної опори навісу. PNG для погодження мають розмір 1920 × 1080, пропорцію 16:9 і профіль sRGB.

| Сцена | SHA-256 зображення від ImageGen | SHA-256 майстра | SHA-256 кадру для погодження |
| --- | --- | --- | --- |
| 02 | `057321ffa23c3266999f12e686622259c42fdcd7a95a321473123c8d5d115499` | `2fbaafd23242f391cacd8ebecf929a86b10147baa1946b024832b1d17f800861` | `acb7a5e887c907df3046181ec924fa6701672ce5ff48142031c27f75bbffbe96` |
| 03 | `61de695533cc4bb1a5aab472b5537b880374b7332f8bd31bf8997ddfa1a38713` | `a6ce39accab29f6e3c0bf61261e6a74f46116ea79fb1453c4535070ce672e312` | `62ce759a50405d6f5276af0111c1fb30bb3348c8b15888777608717d5622252a` |
| 04 | `4c6f2ca96c13257d328cb1905190511d4aae4dd564d2f4034a08b95d0c447757` | `ac8376d334c6e1e8203be97bda97b42f62680647d53ee0cf74125781c1547c88` | `83015331096367f327ccae27f0a79bae69703f7401cf2a0ac42b43e07260d397` |

<details>
<summary>Запит до ImageGen для сцени 02</summary>

Precise-object-edit for the original medieval oil-painted frame "The Silence". Image 1 is the full image to edit. Image 2 is the Golden Age scene, for the oil technique only; its curly-haired farmer is the likeness to avoid. Return the entire unchanged canvas shape of Image 1 with the same woods, earth, rocks, clearing, time of day, scale, and two exact poses. Repaint just the faces, hair and clothing of the two hunters to make them recognizable as two different men.

The nearer hunter at left is in his early forties. Give that same right-facing profile a broad, weathered face, heavier brow and strong aquiline bridge, short straight reddish-brown hair brushed forward with a closely cut nape, a neat square ginger-brown beard and a receding temple. The new hair lies close to the skull, with a little space where the old long curls used to be. He wears a muted deep pine-green wool shoulder wrap in a few large folds above a slate-charcoal hunting tunic, plain grey linen sleeves with turned cuffs, and the same dark trousers. The head remains the same believable size and height and is looking into the same part of the wood. No accessory or fashion change to his bow, arrows, belt, boots, or slouching empty satchel, and keep the exact angle of the arm and grip.

The more distant, right-of-center hunter is a slimmer young adult seen walking away, with straight dark hair under a low soft brown felt cap and a short brick-red or oxblood wool coat belted at the waist. Use a simple shoulder construction with no hood bunched at his neck. Maintain the cooler, lower-contrast colors and restrained brush edges of that distance. Retain the same posture, stride, silhouette scale, quiver, bow, and empty game bag. Neither costume is a uniform. Keep all hands and weapons, surrounding trees, and non-figure pixels as close to Image 1 as possible. Keep the hand-painted directional oil marks, quiet generously sized cloth masses, unbroken hems, natural fingers, soft distance, and original 16:9 framing. No lettering, frame, text, animal or new prop.

</details>

<details>
<summary>Запит до ImageGen для сцени 03</summary>

Precise-object-edit, illustration scene 03 “Famine and Disease” in an existing widescreen sequence of medieval oil paintings. Use Image 1 as the actual painting to edit. Change only the kneeling person at the right of the cow. In the same place and bodily attitude, with the same gentle care, paint a different villager: a sturdy late-middle-aged woman with a broad oval face, high cheekbones, a straight fleshy nose, small worry lines and ash-blond hair laced with silver, tidily drawn back into a low small unadorned braided knot. Her head is bare, with most hair laid in broad, restrained color shapes. Give her a faded slate-blue long-sleeved wool work dress, slightly rolled to the forearms, and a muted oat-brown work apron that follows the mass of the bent knee, falling in a calm broad panel on the right. Dress and apron visibly belong to the same simple preindustrial village, with intact turned hems. Plain brown leather work boots. No belt pouch. A different silhouette, complexion, hairstyle, age and clothing from the young cream-kerchief woman and curly-haired man in the Golden Age scene.

Keep the figure's eye line on the cow's eye. One forearm is extended across the same space so the palm still rests gently against exactly the same point on the cow's forehead; let the fingers follow the forehead and preserve the existing contact. The other forearm rests on the raised knee and the body is stable close to the wet ground. Keep the scale, composition, distances, cow, black droplet, subtle marks on hide, ground, original wooden milk pail and spill, dark crop, mountains, farmhouse and fence fixed in their original places, light and color. Work only inside and immediately at the perimeter of the human silhouette. Image 2 is the approved Golden Age, for the painter’s hand and medium, and shows the two people that this older woman must look different from. Describe her with the same controlled painterly realism and broad oil brushwork as Image 1: calm subdued color masses, directional large folds, no fringe, no busy embroidery, no photoreal fur or skin. Return the complete 16:9 image, no text or border.

</details>

<details>
<summary>Запит до ImageGen для сцени 04</summary>

Precise-object-edit in an existing full widescreen, controlled painterly realist medieval oil illustration. Edit Image 1, "Human Corruption", only where its three villagers stand. Image 2 is the approved "Golden Age", a reference for paint handling and for the two faces and costume palettes which MUST NOT be repeated in the new right-hand couple. The same figures in scene 04 should have different individual faces, builds, hairstyles and garments from each other as well as from the earlier scenes. Preserve the unsettling quiet mood and exact narrative staging; retouch each person in place at the same scale. Keep the porch timber, stone, barrel, pottery, village roofs, horizon, puddles, cool light and 16:9 composition in the same place and colors.

The sick older man at left looks down at his own upturned hand and grips his abdomen. Make him older and markedly gaunter: a nearly bald crown with very short, flat pale-grey hair at the sides, hollow temples, a long lean chin with close grey stubble (no full beard), and a narrow sloped nose. The brows draw together in pain. Dress him in a worn undyed peat-grey coarse wool waistcoat with a plain continuous edge over a faded, dull sage linen shirt with simple rolled sleeves and deep earth-brown trousers. Keep exactly the recognizable small swellings at neck, the dark corruption running from the original raised hand and the original hand geometry. Modest supernatural decay, no added wounds or graphic effects.

The adult witness in the center-right extends the same hand and recoils with the same line of action. Give him a broad smooth-shaven jaw, a shorter wide nose, strong rounded brow, slightly darker sun-worn olive skin, and close-cut dark straight hair, brushed flat backward, with straight quiet edges around the ears and neck. He has a plain long-sleeved muted mustard and brown ochre wool tunic with simple lacing at the neck, no reddish-brown sleeveless vest; his trousers are dark smoke-brown. Retain natural hand and wrist, other hand close to chest, and belt placement. The tunic is old, plain, softly turned at edges with a few large directional folds.

The frightened adult woman on the right is slender with a long face, high forehead, angular eyebrows, dark straight hair parted at center and pulled into a low rope twist; head uncovered. Give her a short dark mulberry wool shoulder wrap fastened with a small plain pin and a muted deep green-grey long skirt over warm-grey linen, with smooth continuous layered hems and restrained warm skin notes. Her hands still cover her mouth and her eyes still fix on the sick man. Preserve existing anatomy and shoes. No additional people, jewelry, props, blood, text or border. Paint only these changed regions using the local broad oil brushwork. Preserve convincing material weight, atmospheric distance and distinct lit faces. No tiny threads, embroidery, shaggy hems, glossy look or uniform texture. Return the entire image with the same full-bleed frame.

</details>
