# «Темна Рішучість» — кулак Вартового

22 грудня 2026 року власник затвердив [ілюстрацію](../evidence/dark-resolve-gauntlet.png) для карти `dark_resolve`. Права рука стиснута в кулак і притиснута до грудей Вартового. Основний акцент на [канонічній латній рукавиці](../../../references/README.md#латна-рукавиця-вартового).

## Художня перевірка

Codex, 22 грудня 2026 року. Застосовано [художній стиль v1.0](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [контроль якості v1.0](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Оглянуто оригінал 1374 × 1145, ігрову текстуру й картку в інтерфейсі.

| Критерій | Оцінка | Спостереження |
|---|---|---|
| Кисть і жест | 9/10 | Тильний бік звернений до глядача. Пальці зігнуті до грудей, долоня та кінчики пальців приховані. |
| Конструкція | 9/10 | Видно широку тильну пластину, рельєфну поперечну пластину над кісточками, окремі сегменти пальців і вузьку рухому ланку на зап’ястку. |
| Світло й матеріали | 9/10 | Теплий відблиск виділяє сталь і бронзову облямівку. Тінь та складки бордової тканини передають контакт із грудьми. |
| Композиція і масштаб | 9/10 | Кулак видно цілком на карті в руці, у вікні нагород і в каталозі. |

**Рекомендація QC — APPROVED.** Видимих дефектів, які потребують виправлення перед інтеграцією, не виявлено. Положення прихованих частин кисті перевірити за цим ракурсом неможливо.

## Інтеграція

[Ігровий WebP](../../../../../game/assets/art/catacombs/overgrown/dark_resolve.webp) збережено без втрат після пропорційного зменшення до 480 × 400 без обрізання. Збережено ідентифікатор, шлях ресурсу та параметри імпорту. Кадрування й ефекти карти не змінювалися.

Godot 4.7.2 Forward+ на віртуальному екрані при 1280 × 720 та 1920 × 1080 завантажив ту саму текстуру в руці, каталозі та нагородах. Перевірено збіг RGB-пікселів WebP і текстури вузла `Picture`. Імпорт завершився успішно. Пройшли 614 перевірок Production F та 622 перевірки правил і каталогу.

## Походження

Вбудований OpenAI ImageGen. Версія моделі й seed невідомі. Референси проєкту — [рукавиця](../../../references/approved/guardian_gauntlet.png), [«Удар»](../evidence/strike-upstroke.png) та [портрет Вартового](<../../../../../game/assets/art/Hero Portraits/guardian-full-length.png>). Окремої ліцензії в метаданих результату не зазначено.

<details>
<summary>Запит до генератора</summary>

```text
Paint a new, intimate closeup for the dark fantasy card "Dark Resolve". One illustration only, landscape 6:5, full bleed, no typography, border, symbols of UI or collage. Use these references for continuity: 1 is the authoritative exact armor construction of the Guardian's right gauntlet and vambrace. 2 shows how that gauntlet looks with fingers curled, as well as our painterly finish. 3 shows the Guardian's breastplate, muted burgundy mantle, bronze clasp and shoulder. Do NOT depict the sword, shield, or an open hand. Completely new pose.
The entire image is a tight crop of this knight's chest as he solemnly presses his armored RIGHT fist over his heart in an oath of grim determination. Seen from just in front of the knight at breast height. Forearm coming from bottom left goes diagonally up toward the center-right of his own breastplate. The fist is CLOSED, physically pressed into the gathered oxblood fabric on the cuirass, knuckles tucked in, empty hand. The back of the gauntlet is toward us with a slight three-quarter turn so we see the breadth of the dorsal plate and the foreshortened bent armored fingers. One compact powerful fist dominates the central 55% of the picture. Whole fist clearly inside the frame, knuckles and hinge rivets have room to breathe. The metal wrist and part of the long tapered ridged vambrace continue naturally out through the lower left edge. At the point of contact there is a soft cast shadow and heavy red folds compressed under the fist. A few subdued chest-plate contours, a small dimly lit matching round bronze clasp high off to the left and a suggestion of engraved shoulder armor are enough to evoke the Guardian. No face, helmet, head, second hand or torso silhouette in the distance. No sword, hilt or object in his fist.
Replicate the construction from image 1 exactly: blackened warm steel, hairline edge of old bronze, restrained surface wear, narrow moving band at the wrist, ONE large plain, subtly ridged back-of-hand plate. A distinct single transverse scalloped knuckle plate with FOUR rounded bosses in one row, each leading into its own articulated finger plates wrapping into the palm. Show four distinct folded fingers, index uppermost, smaller pinky lowest, short overlapping steel lames with tiny hinge rivets. The armored thumb folds over on the far side toward the breastplate and is mostly concealed. The glove reads as a natural clenched human fist at thumbnail scale. Nothing passing through the hand. No chain mail, spikes, claws, oversized studs or extra digits.
Art-directed painterly realism of the supplied illustrations. Have candlelight break across the knuckles and middle ridge, warm broad diffused copper reflections against deep graphite shadow and dark wine-red cloth. In the narrow shadow WHERE THE FIST TOUCHES HIS CHEST, a faint muted olive-green reflected light hints at the corruption he has accepted, restrained and localized, no glowing ribbons or neon. Keep the gauntlet the sharpest, highest-contrast, largest shape. Dim, broad, quiet oil-painted supporting forms, rich darks and soft edges around the margins. No action streaks or motion blur. This is a still, heavy moment of resolve.
```

</details>
