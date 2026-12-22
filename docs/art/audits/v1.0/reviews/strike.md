# «Удар» і канонічна рукавиця Вартового

22 грудня 2026 року власник затвердив [латну рукавицю](../../../references/approved/guardian_gauntlet.png) як канон і обрав для карти [«Удар» варіант зі слідом руху під лезом](../evidence/strike-upstroke.png). [Правила відтворення рукавиці](../../../references/README.md#латна-рукавиця-вартового) застосовуються до наступних ілюстрацій Вартового.

## Художня перевірка

Codex, 22 грудня 2026 року. Оглянуто еталон рукавиці 1536 × 1024, ілюстрацію 1374 × 1145, збільшений хват, ігровий WebP та кадри з гри. Стандарт — контрольований живописний реалізм [Art Direction v1.0](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [Art Quality Control v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md).

| Критерій | Оцінка | Спостереження |
|---|---|---|
| Стиль, матеріали й освітлення | 9/10 | На темній сталі видно теплі відблиски, тонку бронзову облямівку та широкі матові складки плаща. |
| Кисть і конструкція | 9/10 | Чотири ряди рухомих лат згинаються навколо руків’я від спільної рельєфної пластини над кісточками. Окремий шарнір великого пальця видно на еталоні. Саму долоню та великий палець під час хвату закрито. |
| Меч, перспектива й рух | 9/10 | Вістря, центр гарди й навершя візуально на одній осі. Під клинком проходить дуга руху. Склепіння над лезом потемніло після правки. |
| Композиція і читабельність | 9/10 | В області ілюстрації 99 × 83 видно обидва кінці меча. Слід руху не перекриває хват. |

**Рекомендація QC — APPROVED WITH MINOR ISSUES.** У цій проєкції клинок виглядає коротшим відносно руків’я, ніж на [фронтальному зразку меча](../../../references/approved/guardian_sword.png). Власник прийняв цей ракурс. Пропорції для подальших робіт задає еталон меча. Додаткових виправлень для інтеграції не потрібно.

## Інтеграція

[Ігровий WebP](../../../../../game/assets/art/catacombs/card_faces/strike.webp) збережено без втрат у штатному розмірі 396 × 332. Після пропорційного зменшення до 398 × 332 знято по одному пікселю з боків. Оригінал збережено окремо. Шлях ресурсу та розмітка незмінні.

У Godot 4.7.2 Forward+ на віртуальному екрані при 1280 × 720 та 1920 × 1080 підтверджено спільну текстуру в руці, прикладі правил і каталозі. Декодовані пікселі текстури у вузлі `Picture` збігаються з WebP. Штатні тести пройшли без помилок — 614 перевірок Production F і 622 перевірки правил і каталогу.

## Походження

Вбудований OpenAI ImageGen. Версію моделі та seed інструмент не надав. Для першої ілюстрації використано зразки рукавиці та меча проєкту. Для останньої правки власник позначив напрям розмиття на попередній версії.

<details>
<summary>Зразок рукавиці</summary>

```text
Ілюстрація історичного костюма у стилі наданого ескізу. Намалюй одну праву латну рукавицю Вартового, трохи зігнуту в пальцях, тильним боком догори, на тому самому темному тлі. Збережи наявний наруч з бронзовим кантом, вузьку ланку на зап’ястку і плавно вигнуту широку пластину на тильному боці кисті.
Повністю заміни кольчужне плетіння гладенькими сталевими латами. Найважливіша нова деталь — одна окрема поперечна пластина між тильною пластиною кисті й пальцями. Вона перекриває весь ряд кісточок, має чотири м’які округлі опуклості, між ними три улоговинки. Це єдина суцільна рельєфна деталь. Її обидва довгі краї підкреслені вузькими темними швами і теплим відблиском. Вона чітко відділена від великої пластини на кисті. Від її краю починаються чотири рухомі ряди коротких анатомічних пластинок аж до кінчиків пальців. На згинах вони ледь заходять одна на одну. Маленькі заклепки збоку. Великий палець має окремий шарнір збоку кисті й власні латні секції. Видно рівно п’ять пальців, природні пропорції. Рукавиця повністю латна, без кілець, без сітки.
Один мальований ескіз крупним планом, м’яке тепле освітлення, темна воронена сталь, тонке бронзове оздоблення. У кадрі вся рукавиця і наруч, без написів та інших предметів.
```

</details>

<details>
<summary>Ілюстрація «Удару»</summary>

```text
Create the full-bleed painted illustration for a medieval fantasy game card, using the two supplied pieces of equipment together. Wonderful warm, cinematic, dark-fantasy painterly realism. Repose the right gauntlet from the FIRST input into a closed sword grip, holding the exact sword from the SECOND input in mid-sweep. One action, one hand, one complete sword, no figures or opponents. Landscape frame, 6:5 aspect ratio. Illustration only. No print, type, card borders, labels, insets, icons or UI.
A strong readable gesture: a single armored forearm rises from the lower part of the frame toward the right-hand third, a broad fold of deep burgundy cloak whipping behind it. See the BACK of the gauntleted hand actively and firmly clasping the leather hilt. The bright satin steel blade sweeps diagonally from the fist at lower right toward the upper left, with the full tip silhouetted against the dim hall. Broadside view. The full sword is set in from the frame, with space around BOTH point and pommel, hand a prominent focal point at about two thirds across the canvas. A short, very subtle fan of translucent, silvery painterly motion blur trails just ABOVE the moving blade in the arc of a downward swing. The trail widens a little toward the tip and dies away at the guard; preserve the sharp single leading edge. Show movement via cloth and a few drifting warm dust flecks. No magical glow, lightning or duplicate blades.
Match the first reference very closely. Worn, smooth, blackened steel plates with hairline bronze trim and small warm pivot rivets. The tapered ridged vambrace meets a narrow moving wrist band, then the single broad faceted back-of-hand plate. A SEPARATE single scalloped transverse knuckle plate with four subtle domes bridges from its front edge into four individually articulated runs of short overlapping finger plates. FOUR curled plate fingers, snug beside each other with three fine dark seams. Index right next to the guard, little finger toward pommel, thumb behind the leather grip out of view. Realistic human fist, fingers bend around behind the grip, wrist in line with the forearm. No chain mail, no extra finger or hand, no bare skin, no mitten.
Keep the second reference sword faithfully: a long straight tapered steel blade, clean central ridge, bronze guard perpendicular to the blade with a small brass lozenge at center and slim arms with flared ends, dark leather wrap and small rounded brass pommel. Strong unbroken alignment of the tip, blade, center of the crossguard, grip and pommel on one single straight diagonal. Blade length about four times the hilt. Grip emerges from the opposite side of the fist along that same straight line. No jewels or runes.
Set the gesture against dark, softly atmospheric catacomb arches, deep brown and graphite shadows, a little cool silvery light from above, warm amber reflected torchlight shaped around the knuckles and bronze edges. Deep oxblood cloth. Strong light and dark silhouettes for easy reading at a tiny card size. Grouped painterly strokes with selective crisp details, no excessive texture or sparks. Create a unified original action painting that feels alive, not an equipment display.
```

</details>

<details>
<summary>Виправлення напрямку руху</summary>

```text
Precise local edit of this annotated painting. The red strokes in the uploaded picture are the artist's location and direction notes for a sword motion blur. Remove ALL the red annotations in the finished image. Change ONLY the sword's motion smear. The sword is moving UP and toward the right, so ALL of its afterimage belongs BELOW and slightly LEFT of the blade, on the side of the blade facing the burgundy cape and the lower left torch. Completely erase the old sweeping gray trails ABOVE the blade and restore the dark undisturbed vaults there. The upper edge of the sword must border clean, still, dark air. In the area indicated by the red marks immediately UNDER the lower edge of the sword, paint a single natural, soft, translucent fan of steel-colored directional motion blur. A long-exposure painterly drag from the lower edge downward and slightly left in short curved sweeps following those guide directions, feathered into the background. It should span the marked area continuously with a few very delicate streaks, visibly longer near the tip (about one tenth of frame height) and tapering smoothly to nothing at the guard. No individual lines from the drawing, no second blade, no glow or magic. Preserve the razor-sharp exact solid original sword, both edges, single tip, perfectly aligned blade, guard, hilt and pommel. Keep the armored hand and four curled plate fingers, grip, wrist, all folds of the cloak, catacomb architecture, torchlight, color grading and painterly finish unchanged. Exact same 6:5 composition, crop and scale, no text. Return only the corrected, unmarked illustration.
```

</details>
