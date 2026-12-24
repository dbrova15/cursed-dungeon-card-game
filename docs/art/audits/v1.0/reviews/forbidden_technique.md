# forbidden_technique

## «Заборонений Прийом» зі зворотним хватом · 22 грудня 2026 року

Власник затвердив [ілюстрацію з цілим плащем](../evidence/forbidden-technique-gauntlet.png). Codex перевірив її за Art Direction та Art Quality Control v1.0 з урахуванням [еталона рукавиці Вартового](../../../references/README.md#латна-рукавиця-вартового).

| Критерій | Бал із 10 | Результат |
|---|---:|---|
| Стиль і деталі | 9,5 | Зброя та рукавиця чітко виділяються на тлі приглушених арок. |
| Композиція й інтерфейс | 9,5 | Кисть, гарду та вістря видно в руці, нагородах і каталозі за обох роздільностей. |
| Анатомія й контакт | 9,5 | Лікоть зігнутий, чотири пальці обхоплюють руків’я. Клинок виходить із боку мізинця. Контакт прихованого великого пальця перевірити неможливо. |
| Конструкція й тканина | 9,6 | Тильна пластина і суцільний захист кісточок зберігають форму. Краї обох складок ліворуч і нижніх полотнищ цілі. |
| Геометрія | 9,5 | Грані сходяться до вістря. Гарда розташована поперек спільної осі клинка й руків’я. |
| Світло й матеріали | 9,8 | Матова бордова тканина відрізняється за блиском від сталі й бронзи. |
| Ефекти | 9,5 | Туман та іскри залишаються за клинком. |
| Технічна готовність | 10 | Статичне зображення імпортовано. Вузли інтерфейсу завантажують належний ресурс. |

**Рекомендація QC — APPROVED.** Затвердження власника отримано окремо. Критичних або істотних дефектів у видимих частинах немає.

### Інтеграція й перевірка

[Файл у грі](../../../../../game/assets/art/catacombs/overgrown/forbidden_technique.webp) зменшено пропорційно з 1374 × 1145 до 480 × 400 фільтром Lanczos і збережено у WebP без втрат. Ідентифікатор, шлях, налаштування імпорту, кадрування та ігровий ефект збережені.

У тимчасовій копії проєкту Godot 4.7.2 після чистого імпорту пройдено 614 перевірок Production F і 622 перевірки правил та каталогу. У Forward+ на програмному рендерері llvmpipe оглянуто кадри при 1280 × 720 та 1920 × 1080. В обох випадках виконано по 10 графічних перевірок без помилок. Рука, нагорода й каталог використовують ту саму текстуру. Сценарій запуску повернув код 1 через попередження про перетворення RGB8 на RGBA8. Значення RGB імпортованої текстури у вузлі `Picture` побайтово збіглися зі зменшеним оригіналом. На фізичній відеокарті не перевірено.

### Походження

Ілюстрації проєкту, вбудований OpenAI ImageGen і локальне суміщення виправлених ділянок у Godot. Точна версія моделі, seed і окремі ліцензійні дані не надані.

<details>
<summary>Запити для уточнення пропорцій меча й відновлення країв плаща</summary>

```text
Precise-object-edit. Make one localized retouch of image 1, a wide horizontal working detail of a medieval dark fantasy painting. Keep exactly the same widescreen crop, scale, viewpoint, soft firelight, floating embers, red cape and dark smoky setting. Image 2 is a registered size and silhouette guide for the steel blade only, at the exact target position. Image 3 identifies the construction of the two rigid gauntlet plates, which are locked and must remain exactly as in image 1. Do not introduce a second sword, a second gauntlet, or any other object.

Shorten the steel blade of image 1 by 6.5 percent from the TIP ONLY, keeping the guard and hand fixed on the right. Match the blade outline and pointed tip location in image 2. The new tip should be at x=10.4% of canvas width and y=50%, to the right of the original tip and slightly higher. Fill the old point's space with the surrounding dark muted ochre mist. Give the forward third more width, tapering symmetrically later just like image 2. The blade is one dead straight rigid double-edged steel sword, maintaining almost parallel edges for over half its length. Its central ridge runs horizontally from its point to the exact middle of the existing crossguard and continues on the same axis as the grip and pommel. Retain the two worn steel planes, the hairline warm highlight along the ridge, subdued light in the tip and subtle scratches from image 1. Preserve the dark steel near the guard. The original bronze guard is locked.
On the RIGHT of the fist only add one extra dark brown leather wrap, extending the short visible leather-bound section by 15 pixels of this 1920-wide working crop. Translate the same small domed bronze pommel and collar by these 15 pixels to the right without changing their size, silhouette or ornament. Leave the four fingers, thumb tucked behind grip, existing right-hand reverse grip, little finger at guard, raised back plate, one-piece scalloped knuckle plate and all wrist armor untouched. Match the first image faithfully. No flare, no glowing magic streaks, no extra decorations, no text, no annotations, no frame. Return just the edited wide painting.
```

```text
Precise-object-edit. Restore the dark oxblood wool cloak of the knight in IMAGE 1, a complete landscape 1374 x 1145 dark-fantasy painting. The entire cloak must be WHOLE, intact, well tailored, with an unbroken smoothly turned-under matching burgundy hem. This is an exact localized repair of the cloth outlines. Preserve the original large sweeping windblown folds, billowing toward the left from the same clasp, the heaviness, worn matte wool, deep near-black red in shadow, subdued amber edge light and the existing composition. A very narrow self-fabric turned hem in the same dark red follows the curves of the cloth, visible by thickness and shadow only. No bright edging, no ornate border.
Repair every damaged area, including all four locations: (1) The upper LEFT waving cape corner in front of the flame at the top and the inner dip of that fold. Make it one smoothly curving continuous piece of cloth with a clean turned edge, no sharp torn points; retain the visible torch. (2) The second large billow across the middle LEFT has gaping ragged holes: complete that broad fold so its entire free end and all overlapping returns are smooth, intact, gently rounded and substantial. Keep the negative space between the main waves and the clear air above the blade. (3) At the very BOTTOM below the sword on the left of the armored thigh restore the whole lower cloth panel, filling the notch and missing pieces with substantial red cloth. Let it fall out through the bottom of frame. (4) At the BOTTOM RIGHT, below the belt and next to the armored thigh, remove every ragged strip and all torn-out notches so a continuous drape of deep burgundy fabric flows off the bottom of frame. No shredded ends at the bottom. Follow all edges from corner to corner. No rips, frays, holes, scallops, strips, tendrils, tassels, burnt edges or loose threads anywhere.
Lock the entire rest of the picture: retain the same framing, exact knight, helmet, front folds at the chest, round clasp, armor, forearm, belt and pose, crypt, greenish-gold atmospheric mist, fire and light. Preserve precisely the single straight blade, tip position, bronze guard, handle, pommel and reverse grip. IMAGE 2 is a construction reference only for the already correct intact gauntlet. Do not transfer its pose. Keep the fist of IMAGE 1 completely unchanged with rigid hand plate and rigid continuous knuckle plate, four curled fingers and thumb behind the grip. No new elements, no text or graphics. Return the entire same landscape illustration with only the damaged cloth repaired.
```

</details>
