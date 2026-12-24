# restrained_step

## «Стриманий Крок» із цілим плащем · 22 грудня 2026 року

Власник затвердив [цю ілюстрацію](../evidence/restrained-step-gauntlet.png). Codex перевірив її за Art Direction та Art Quality Control v1.0. Референсами були [повнофігурний портрет](../../../references/README.md#портрет-вартового), [латна рукавиця](../../../references/README.md#латна-рукавиця-вартового) й [плащ із «Забороненого Прийому»](../evidence/forbidden-technique-gauntlet.png).

| Критерій | Бал із 10 | Результат |
|---|---:|---|
| Стиль і деталі | 9,6 | Виділені шолом, щит і передня нога. За фігурою знижено контраст. |
| Композиція й інтерфейс | 9,5 | На карті вміщаються вся постать, щит і обидві стопи. Збережено напрямок кроку. |
| Анатомія і хват | 9,3 | Від плеча видно зігнутий лікоть, наруч та кисть. Обід перекриває пальці. На передню стопу припадає основна вага, задня п’ята піднята. |
| Конструкція | 9,5 | На кисті видно суцільну тильну пластину й окремий захист чотирьох кісточок. Контур рукавиці відділено тінню від обода. |
| Тканина | 9,4 | Краї плаща та поли під латами цілі, утворюють широкі складки. |
| Перспектива | 9,4 | Обід утворює рівний еліпс у ракурсі. Лицьова сторона щита спрямована назовні. |
| Світло, колір та ефекти | 9,6 | Теплі відблиски відділяють сталь і бронзу від матової тканини. |
| Технічна готовність | 10 | Імпорт і показ в інтерфейсі перевірені. Статична карта. |

**Рекомендація QC — APPROVED.** Рішення власника отримано. На попередній версії рука зливалася з ободом. Після перемальовування межа читається. Дальня рука, пальці й кріплення на звороті щита залишаються прихованими, їхню конструкцію за кадром оцінити неможливо. Обов’язкових правок для статичної ілюстрації немає.

### Інтеграція й перевірка

[Текстуру у грі](../../../../../game/assets/art/catacombs/overgrown/restrained_step.webp) збережено у WebP без втрат після пропорційного зменшення з 1374 × 1145 до 480 × 400 фільтром Lanczos. Шлях, UID, налаштування імпорту, ціна й ігровий ефект збережені.

Після чистого імпорту в тимчасовій копії проєкту Godot 4.7.2 пройшли 614 перевірок Production F і 622 перевірки правил та каталогу. У Forward+ на llvmpipe оглянуто руку, нагороду та каталог при 1280 × 720 і 1920 × 1080. Пройшли по 10 перевірок на кожній роздільності. Усі три місця використовують ту саму текстуру. RGB у вузлі `Picture` збігається зі зменшеним оригіналом попри повідомлення рендерера про перетворення RGB8 у RGBA8.

При першому закритті графічного тесту Godot повідомив про невивільнені ресурси. Після завершення роботи сцени та звільнення посилань у тимчасовому сценарії перевірки обидва запуски завершилися без цієї помилки. Код гри не змінювався.

### Походження

Вбудований OpenAI ImageGen. Перемальовування за позою з попередньої карти, потім локальне уточнення двох пластин кисті й перенесення виправленого фрагмента у Godot. Номер моделі, seed й окремі ліцензійні дані генератор не надав.

<details>
<summary>Запити для ілюстрації та корекції рукавиці</summary>

```text
Use case: identity-preserve. Redraw IMAGE 1, the horizontal card illustration “Restrained Step”, from scratch as one richly painted finished illustration. Respect the exact dynamic composition and full figure of image 1, replacing the original costume with that of the canonical Guardian in IMAGE 2. Landscape canvas, 6:5 aspect ratio, full bleed. No card border, text or UI.

Reference hierarchy: IMAGE 1 is solely the pose, camera, silhouette, placement of the shield and setting. IMAGE 2 is the approved character portrait. Reproduce its helmet silhouette, faceplate, pauldrons, riveted burnished dark steel armor with restrained bronze edge trim, knee cops, articulated boots, round wooden shield and palette with great fidelity. IMAGE 3 is the construction of the plate gauntlet and vambrace. IMAGE 4 is ONLY a reference for intact wine-red fabric and the painterly finish of the armor, disregard its sword and action. Only one knight, one round shield and empty space around them. In this pose no sword, blade, hilt, sheath or other weapon is visible.

Composition: low side-on three-quarter view like IMAGE 1. The knight takes a cautious, powerful braced step towards the RIGHT. He is leaning forward into his shield, visor facing right slightly down. The front knee bends over the forward planted foot on screen right, rear leg extended to screen left with heel slightly lifted and ball of foot grounded. Anatomical leg length with plausible hips beneath the fauld, real weight on the stone floor. Show the complete helmet, full cloak and both whole feet including toes and heels, all within the middle 88 percent of the image height. Let the floor line be at 89 percent. Helmet near horizontal 57 percent, shield center approximately x62%, y39%, forward foot at x73%, trailing foot at x15%. Dynamic diagonal from the rear foot to the helmet. The shield is braced ahead of his chest, beneath the helmet and just above the forward knee. Retain the strong side silhouette. The shield should be prominent, around 39–42 percent of the picture height.
The shield is round, seen obliquely as a regular vertical ellipse as in image 1. Reproduce the exact face from IMAGE 2, dark wooden planks, single continuous riveted bronze rim, domed bronze center boss and four raised bronze flared spearhead arms of its cross at the four cardinal points. Clean exterior, no straps or hands on the front. Follow the visible arm continuously from the large engraved near pauldron through a clearly bent protected elbow, tapering ridged vambrace and short articulated wrist to the armored hand tucked BEHIND the shield. Show the back of the gauntlet just to the left of the rim, with clearly separated rigid dorsal plate and a single scalloped transverse knuckle plate with four fixed rounded lobes as in IMAGE 3. Metal remains rigid. Fingers curve on the inside, occluded by the shield. The raised rim occludes the grip with a narrow contact shadow. Far arm naturally hidden by torso and shield.
Preserve the exact swept domed helmet with narrow horizontal eye slit, pointed lower visor and slim vertical breathing slots of IMAGE 2. No exposed face. The deep oxblood cloak fastens at the neck, sweeps left behind the moving figure in two or three broad heavy folds, just above the trailing leg. Its curved lower edge and the cloth under the hip armor have clean, smoothly turned, completely continuous sewn hems. Solid cloth with weight and a slight billow, absolutely NO tears, streamers, fraying, jagged edges, holes or ragged cloth anywhere.
Controlled painterly realism. Rich, tranquil dark stone catacomb vaults and columns receding into subdued atmospheric shadow, a few soft distant amber candle lights, rough old flagstones and convincing contact shadows. Subtle directional warm light grazes the visor, shield boss, gauntlet and forward greave, giving legible separation from the background. Restrained, exquisite painting, warm steel with dark brown shadows and narrow bronze accents, muted dark reds. Prioritize clean shapes, clear silhouette and selective crisp highlights that read as a small game card. Avoid orange wash, excessive gold ornament, busy scratches, effects, magic, speed lines, strong blur, photographic CGI, or rendered text. One cohesive image.
```

```text
Precise local paint correction of image 1, a magnified detail of a game illustration. Treat image 1 as a locked canvas. Return that same horizontal 6:5 detail of arm and shield at the SAME viewpoint and proportions. Change only the tiny area of the gauntlet in the gap between the cuff and shield, around x46 to 65 percent, y38 to 68 percent of the canvas. Image 2 is the exact approved plate construction and material of the gauntlet, viewed at a different angle.

On the hand visible between the thin bronze-trimmed wrist ring at the left and the wooden shield rim on the right there are currently several unwanted long metal slats. Replace those strips with ONE solid, smooth and undivided convex dark steel plate over the whole back of the hand. It flares subtly towards the knuckles. It has a single subtle raised central ridge running out from the wrist in line with the forearm, a warm reflected highlight, and a thin bronze border along its edge. Use one uninterrupted sheet of metal with absolutely NO seams, cuts, cracks, grooves or stripes across its surface. Immediately against the shield, connect this broad solid plate to ONE separate scalloped knuckle bar with four small rounded knuckle bumps in a single vertical row, sculpted together as one continuous rigid piece with a slightly undulating bronze lip, exactly as in image 2 but rotated to the pose of image 1. Hold their proportions and the width of the wrist. The fingers and thumb holding the internal handle disappear entirely BEHIND the shield. The original narrow shadow between hand and near rim stays, the metal rim is in front of the hand. No fingertips on shield exterior. Do not show exposed skin. Do not move the hand, shield edge or wrist. The near forearm runs from left to right. Keep original value range and soft dark bronze reflected firelight in this shaded detail, no new light source. Preserve the existing elbow, vambrace, wrist ring, armor, shield, wood planks, rivets, cloth and the framing of image 1. No text. No full character. No other objects.
```

</details>

## Архівний огляд попередньої ілюстрації

Наведені нижче висновки від 3 грудня стосуються зображення до заміни.

- Дата огляду — 2026-12-03.
- Файл — `game/assets/art/catacombs/overgrown/restrained_step.webp`.
- Тип і використання — Карти навичок. `game/data/content/cards.json#restrained_step → HUD.display_hand; UI підготовки/вибору → BattleCard.show_card; game/data/content/rewards.json#restrained_step → RunRewardCards.add_reward`.
- Стандарт — Art Direction і Art Quality Control v1.0. Масштаби та умови огляду — Окрема мініатюра, повний кадр і збільшена ділянка; Кадр Godot Forward+.
- Докази — [Доказ 1](../evidence/720-hands.jpg), [Доказ 2](../evidence/source-defect-crops.jpg) (фрагмент B).
- Генератор, seed і вихідний бриф — дані для цього арту в аудиті не встановлено.

## Оцінки

| Критерій | Бал із 10 |
| --- | --- |
| Стиль | 8 |
| Анатомія | 7 |
| Матеріали | 8 |
| Освітлення | 8 |
| Перспектива | 8 |
| Ієрархія деталей | 8 |
| Читабельність у грі | 8 |
| Загальна оцінка | 7 |

Візуальний шум — середній по краях плаща.

## Знахідки

- **MAJOR · CONFIRMED.** Кулак посередині зліва візуально зливається з переднім краєм щита та накладкою. Хват нерозбірливий.
- **PROBABLE.** Кисть виглядає розміщеною перед площиною щита. Реальне кріплення може бути закрите.
- **UNVERIFIABLE/OBSCURED.** Ремінь/держак на звороті, пальці в броні.

## Що зберегти

Вага спрямована на передню ногу, плащ і круглий щит перегукуються з героєм і Захистом.

## Корекція і приймання

Локальна реконструкція хвату з опорою на референс щита. Зчитуються рука, край щита, напрям і кінчик кожного клинка. Герби, обладунки та посадка карт збережені.

Перевірка після правки — Накладка побудови, вихідні кадри у збільшенні, ті самі карти при 720p та 1080p.

Рекомендація — **REVISION REQUIRED**. Поточну технічну прив’язку встановлено в інвентарі. Художній випуск кандидата залежить від повторної перевірки та рішення власника. Пов’язане завдання — [ART-P1-01](../ART_CORRECTION_ROADMAP.md).
