# «Караючий удар» · Забутий Раб

23 грудня 2026 року · огляд Codex · `enemy_forgotten_slave.intent.e`

Власник погодив другу версію [ілюстрації п’ятого наміру](../../../../../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.e.webp). Забутий Раб б’є ланцюгом по щиту Вартового. За основу взято попередню композицію карти. Для товщини заліза використано [«Захист кайданами»](enemy_forgotten_slave.intent.d.md), для конструкції щита — повний портрет Вартового `guardian-full-length.png`.

## Художня перевірка

Стиль Controlled Painterly Realism. Застосовано [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Переглянуто оригінал 1369 × 1149, збільшені ділянки кулака, ланцюга та обода, текстуру 396 × 332 і карту з областю ілюстрації 99 × 78.

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Стиль і деталізація | 9,4 | М’які контури арок і приглушена імла виділяють передній план. |
| Композиція й читабельність | 9,3 | Дуга веде від кулака до обода щита. Місце удару видно всередині рамки. |
| Анатомія і взаємодія | 9,3 | Плече, зігнутий лікоть і зап’ясток узгоджені з напрямком удару. |
| Спорядження | 9,4 | Суцільний обід, чотири бронзові накладки й умбон на темному дереві. |
| Перспектива | 9,2 | Ракурс круглого щита збережено при зміщенні ближче до центру. |
| Матеріали й світло | 9,4 | Вузькі відблиски на залізі відрізняються від теплішої бронзи. |
| Ефекти | 9,4 | Іскра збігається з точкою контакту ланки з ободом. |
| Технічна готовність | 9,5 | Імпортована текстура збігається з погодженою. Обидва екрани перевірено. |

**Висновок QC — APPROVED WITH MINOR ISSUES.** У першій версії кінець ланцюга нагадував скобу. Після корекції остання замкнена ланка торкається обода в одній точці. У полі 99 × 78 іскра читається як світла точка (CONFIRMED, MINOR). Цю деталь погоджено. Частину ланок і великий палець закрито хватом, руку Вартового закриває щит (UNVERIFIABLE). Подальших правок за цим погодженням немає.

## Інтеграція та перевірка

Текстуру замінено за чинним шляхом без зміни UID, параметрів імпорту, механіки чи локалізації. Файл WebP записано без втрат із погодженої версії 396 × 332. Пікселі після імпорту в Godot 4.7.2 звірено з PNG.

В ізольованій копії проєкту пройшли імпорт, 614 перевірок ProductionF і 622 перевірки RulesCatalog. У Forward+ при 1280 × 720 і 1920 × 1080 виконано ще по 12 цільових перевірок. Кадри бою й каталогу переглянуто в обох розмірах. У сцені `RunScreen.tscn` перевірено `Interface/HUD/Intent/Picture`, властивість Texture. Для відтворення потрібен п’ятий намір Забутого Раба. Карта показує 6 шкоди й умовну «Кісткову неміч». У каталозі та бою завантажується одна текстура.

## Походження

Джерела — матеріали проєкту та погоджена власником генеративна правка OpenAI ImageGen. Точна модель, seed й окрема ліцензія інструментом не надані. Майстер і проміжний PNG збережено окремо від ігрових ресурсів.

| Файл | SHA-256 |
|---|---|
| Попередній WebP | `703fa336f5284c008d8197da90dd659be189825b26cc31ac635cd492f10e9c67` |
| punishing-strike.png | `f5047d1fc6fa4d41faf5aff8730d4b9040cb82c756fcc51607016344ef7bd671` |
| punishing-strike-396.png | `5a0ce37459bd62a526e046c27dd79dc4060c635c82ac34dc74624b06fb848b04` |
| Ігровий WebP | `b57faf0264b42719e1664e2c1d88e528b5d39f0874e286cf97af90180b39169e` |

### Оригінальний запит

```text
Use case: precise targeted edit for the illustrated game card “Punishing Strike”. Return ONE unframed, edge-to-edge landscape painting with the same 396:332 (1.19:1) aspect ratio and crop as Image 1. Image 1 is the ONLY image to edit. It locks the camera, the lean prisoner's right-facing profile, arm, fist, dark tattered brown tunic, muted umber/olive palette, arches, shadow masses, and the view and angle of the shield in the foreground. Image 2 is solely a material and design reference for the chunky, consistently thick oval iron links and wrist cuff on this same man. Do not borrow its sword, pose, front view or second fist. Image 3 provides the Guardian's round wooden shield construction only. Its owner is entirely outside this composition.

The intended read at a tiny 99 x 78 pixel size is a FORCEFUL CHAIN STRIKE. Make the swung chain much more legible on the dark background. Keep the man's clenched right fist and wrist cuff and the curving path from the fist toward the top left quadrant of the shield. Use a SINGLE length of short heavy oval linked dark iron with clearly interlocking links of constant metal thickness. Make these links a little larger than the very small ones in Image 1, all of consistent, sturdy gauge. Give the two or three links nearest the shield a narrow, warm light catching the edges. Show the chain bending OVER the raised bronze rim on impact with a last link curling just past the lip, partly occluded by the rim, conveying momentum. Move the contact point in from the right edge to roughly 73% of image width and 48% height by moving the shield a little toward frame center. Keep a clean, tiny warm impact spark only where iron strikes the rim. Keep the fist, the sleeve, the character’s identity, gaunt lean anatomy, the perspective and face identical to image 1. Retain the same circular shield in perspective with dark wood, riveted bronze rim, round boss and four matching sculpted bronze fleur arms at right angles. Keep the same tilt, permissible natural foreground crop, no straps in front. No added body, no flying debris, no crack, no explosion, no glowing link, no additional weapon or trailing chains, no extra fingers, no text or UI. Controlled painterly realism with calm soft distant arches, material-specific light, no overall brightening or aggressive sharpening.
```

### Корекція останньої ланки

```text
Precise localized retouch of the one supplied illustration. Change ONLY the final link of the chain, where it strikes the very top edge of the shield near the tiny orange spark (80% across, 47% down). It currently resembles an inverted U fixed onto the shield at two points. Remove that U entirely. In its place show the very last link of the swinging chain as ONE WHOLE FREE-FLYING CLOSED OVAL IRON RING viewed from the side on a shallow downward diagonal, passing through the preceding link. Its entire silhouette must be visible against the dark air including a distinct rounded lower edge. Let the BOTTOM of its curved outline graze the TOP of the bronze rim at exactly one tangent point, with a single tiny amber spark underneath it. The rim of the shield below this loose link is continuous, solid and clean, with no holes, no hook, no staple, no attachment, no embedded iron. Keep the last oval link the same gauge as every other link. Show the subtle rebound of the end of a chain being swung as a whip. The shield and the swung chain are two independent objects.
Preserve the rest of this illustration as exactly as possible, composition, same right-facing face and hair, anatomy of the bent arm, grip, cuff, tunic, chain's weight and starting position, exactly the existing round shield in perspective including the four bronze ornaments and circular boss, light, environment and crop. No added characters, no changes to framing or style, no text. Return the full landscape painting at the exact input aspect.
```
