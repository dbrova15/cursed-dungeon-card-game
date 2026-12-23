# «Контрудар» · 22 грудня 2026 року

Власник затвердив нову ілюстрацію Вартового для `lab_counterstrike`. [Ігрова текстура](../../../../../game/assets/art/catacombs/overgrown/lab_counterstrike.webp) оновлена за тим самим ідентифікатором. Вартовий піднімає щит, щоб відвести удар, і відповідає мечем під його краєм.

## Художня перевірка

Огляд Codex за [художнім стандартом](../../../Cursed_Dungeon_Art_Direction_v1.0.md) і [правилами перевірки](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Референси — [затверджений портрет Вартового](guardian_portrait_engraved.md), [рукавиця](../../../references/approved/guardian_gauntlet.png) та [меч](../../../references/approved/guardian_sword.png). Перевірено майстер, збільшені фрагменти кисті, клинка і щита та карту в інтерфейсі.

| Критерій | Оцінка | Спостереження |
|---|---:|---|
| Стиль, матеріали та освітлення | 9/10 | На темних латах видно мідну облямівку й гравіювання. Відблиск на краю щита виділяє момент захисту. Плащ зберігає суцільний край. |
| Композиція та інтерфейс | 9/10 | Шолом, щит і весь меч читаються в ділянці 99 × 73. Обидва рядки ефектів залишилися на місці. |
| Анатомія й хват | 9/10 | Праву руку видно від наплічника до зігнутого ліктя й рукавиці з суцільним захистом кісточок. Чотири пальці зімкнуті на руків’ї. |
| Спорядження та перспектива | 9/10 | Вісь клинка продовжується крізь гарду до навершя. Ліва рука заходить за край щита. Накладки й умбон на зовнішньому боці. |

Невидимі деталі — хват під щитом, внутрішні кріплення, великий палець за руків’ям і стопи. Висновок QC — **APPROVED**. Підтверджених критичних або суттєвих дефектів не виявлено.

## Підключення та перевірка

Погоджений зразок 396 × 332 закодовано у WebP без втрат. Пікселі текстури, яку завантажив Godot 4.7.2 Forward+, збіглися з погодженим зразком. Для руки, арени й нагород залишено погоджене кадрування в [CardView](../../../../../game/ui/CardView.tscn) з відступом 8 пікселів угорі від вихідного файлу, що зміщує ілюстрацію на 3 пікселі вниз від центру у штатній карті. Каталог показує повну текстуру.

При 1280 × 720 та 1920 × 1080 пройшли по 28 цільових перевірок, зокрема в руці, на арені обома мовами, в нагородах і каталозі. У чотирьох тестових сценах пройшли 2 138 перевірок. Після завершення MVP Godot повідомив про невивільнений аудіоресурс `catacomb_whisper_presence.wav`. Під час окремої графічної перевірки помилок не зафіксовано.

- Майстер PNG 1374 × 1145 · SHA-256 `6573249e33c74fa43ac686afbd1da3c5bb2736ff6f9e9b9d621aa17059527501`.
- Ігровий WebP · SHA-256 `5bab1ff522ff14f0b802e044afac8de59eb1cbb927e074d527aff3728a37e36a`.
- Створено вбудованим OpenAI ImageGen за матеріалами проєкту. Модель, seed та окремі відомості про ліцензію інструмент не надав.

## Запит до генератора

```text
Paint from scratch one finished landscape card illustration, “Counterstrike”, for Ardum: Curse of Astenard. Re-stage the exact Guardian knight from the supplied approved portrait in a new dynamic fighting pose. This is a full-bleed single painted scene, no frame or writing. Near-square LANDSCAPE 6:5, ideally 1374 x 1145.
Design references in order: (1) The approved full-length Guardian portrait is the absolute authority for this one knight, his silhouette, proportions, helmet, round shield, materials, cloak, lighting and painting style. Study and match it closely. (2) Construction reference for the sword hand only: that exact gauntlet is now gripping the sword, with engraving as in reference 1. (3) Physical design and proportions of his one straight sword; rotate it into the scene. The new picture must look painted by the portrait artist for the same game.
Narrative: he just caught an attack on his raised shield and is instantly driving the point of his sword back out under its rim. One solitary, battle-ready armored Guardian facing screen-right in 3/4 view, seen from slightly below chest height on the sword-arm side. Medium close dynamic action shot cropped at his thighs. He dips and leans forward to the right, head tucked, torso twisting, in a braced low stance. Clear triangular composition, with three effortlessly readable shapes even at thumbnail size: helmet upper left of center, prominent tilted round shield held high in the upper right, bright blade in the lower middle going to the right just below the shield with a little dark air between. His LEFT arm (far side) reaches behind the shield, his hand hidden securely on the back; shield is braced outwards at shoulder height turning a blow aside. Show its whole round disk as a believable foreshortened ellipse. A single white-gold glint on the upper right rim with just 3-4 tiny dying flecks hints at the instant of deflection, no visible enemy. His RIGHT shoulder on image left, right upper arm back, visible bent armored elbow and broad tapered vambrace, a straight wrist leading to the clenched fist in the lower left third close to the guard. The hand drives the one-handed sword in a low rising thrust from left to right across the foreground toward an unseen foe, only a shallow upwards angle, tip just inside the right edge. Its silhouette must read in front of darker negative space; no intersection with shield. Keep the whole sword from pommel to tip in view. One shared straight centerline from small round brass pommel through tight brown leather grip, diamond-centered bronze crossguard with flared tips perpendicular to it, and a long clean two-edged tapered steel blade with straight center ridge. No bend or offset. Natural single-handed forward grip, index next to guard, thumb wrapped behind, four articulated curled fingers under a SINGLE rigid scalloped knuckle plate, one rigid engraved back of hand plate. Use natural arm length and wrist angle. No second sword.
Reproduce the precise smooth rounded ribbed helmet from the portrait, slim black horizontal eye slit with no eyes, one round side pivot, bronze-trimmed sharply angled enclosed faceplate with four elongated vertical vents on visible side. Dark burnished warm steel plate with restrained aged brass edges, a distinct engraved branching pattern on the layered right pauldron and gauntlet. Flowing deep oxblood burgundy cloth with clean, continuous, sewn hems throughout, round eight-pointed star clasp. His left shield must match portrait exactly: dark wood, warm riveted bronze perimeter, raised round central boss and FOUR raised bronze fleur-de-lis spearhead ornaments at cardinal points, nothing strapped across its face.
Warm grazing candlelight on the helmet, metal, blade and shield rim, deep matte shadows, subtle reflected light. Dim vaulted stone catacomb in atmospheric recession, soft distant candles, low contrast dark background. Controlled painterly realism, intentional edges and highlights, sober and weighty. Maintain the bronze, charcoal and dark wine palette of the portrait. Protect the card crop: leave ~9% air above helmet and shield, all key action inside central 80% of height, bottom 12% expendable cloth and thighs. No ripped fabric, holes, tatters or shredded hems, no fantasy spikes, no plume, no magical streaks, no intense bloom, no orange wash, no extra limbs, no text, no UI, no logo.
```
