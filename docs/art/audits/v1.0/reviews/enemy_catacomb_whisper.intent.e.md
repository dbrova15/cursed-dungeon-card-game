# «Дотик мороку» · Катакомбний Шепіт

23 грудня 2026 року · огляд Codex · `enemy_catacomb_whisper.intent.e`

Власник погодив [ілюстрацію п’ятого наміру](../../../../../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.intent.e.webp) з одним шлейфом, який тягнеться до обода щита. Бічні завитки приглушено. Збережено обличчя духа, тиху захисну млу навколо нього й кам’яний фон. Для кольору й країв мли використано портрет Катакомбного Шепоту.

## Художня перевірка

Огляд за [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) і [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Переглянуто повний кадр 1369 × 1149, збільшене місце контакту, текстуру 396 × 332 і область ілюстрації 99 × 83.

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Стиль і деталізація | 9,3 | Приглушені арки й вибіркові відблиски підкреслюють обличчя. |
| Композиція | 9,4 | Один шлейф веде до обода в правому нижньому куті. |
| Анатомія | 9,2 | Видиме обличчя лишається прочитаним у млі. |
| Спорядження | 9,4 | Обід, заклепки й темна деревина збережені у фрагменті щита. |
| Перспектива | 9,2 | Дуга обода зберігає ракурс. Положення дуги трохи відрізняється від попереднього кадру. |
| Матеріали й світло | 9,4 | Біля кінця шлейфу є короткий теплий відблиск на металі. |
| Ефекти | 9,4 | Бічні пасма згасають, шлейф до щита видно цілісно. |
| Технічна готовність | 9,5 | Збережено розмір і параметри імпорту, перевірено ресурс у бою й каталозі. |

**Висновок QC — APPROVED WITH MINOR ISSUES.** В ігровому розмірі шлях шлейфу читається, короткий відблиск на ободі виразніший на збільшенні (CONFIRMED, MINOR). Повний контур щита, хват і кріплення за кадром (UNVERIFIABLE). Показаний результат погоджено.

## Інтеграція

PNG 396 × 332 перетворено на WebP без втрат. UID `uid://v0r02itnkatk` і параметри імпорту збережено. У `RunScreen.tscn` для наміру на d6 = 5 вузол `Interface/HUD/Intent/Picture` і запис «Наміри» в каталозі використовують одну текстуру. Пікселі імпортованої текстури збігаються з погодженим PNG. Дія завдає 3 шкоди, дає ворогові 3 блоку й накладає «Гниття плоті» за чинними правилами.

У Godot 4.7.2 пройшли 614 перевірок ProductionF, 622 перевірки RulesCatalog і 9 цільових перевірок бою та каталогу. Додатково пройшло по 12 перевірок у Forward+ при 1280 × 720 та 1920 × 1080. Знято кадри обох екранів.

## Походження

Ілюстрація — погоджена генеративна правка OpenAI ImageGen з проєктних ресурсів. Модель, seed та окрема ліцензія інструментом не повідомлені. Майстер збережено поза ігровими файлами.

| Файл | SHA-256 |
|---|---|
| Попередній WebP | `07e55dd0eee5b4c09bb3528eda36a9cefd74ac0f1ef41f0a09f409a3c311bb13` |
| Майстер PNG | `120e1bcd93eaf4b8561f622a931f2b9ca5fbf4478d7c3959ebb16d3ed09c41a6` |
| Погоджена текстура PNG | `5b2609560d50669a9c503feb61453bd3423d65172fe77082186f3664a7d17df3` |
| Ігровий WebP | `a4dcce719ba3b372798c09773423293efc9b04eea09601279b1cbc0e7ea1528e` |

### Запит OpenAI ImageGen

```text
Use case: precise-object-edit. Localized revision of the existing dark fantasy card image “Touch of Darkness.” Input Image 1 is the only artwork to edit. Input Image 2 is the approved portrait of the same Catacomb Whisper spirit, a reference only for the muted olive-gray mist and soft edges. Return one complete landscape painting with the exact crop and approximately 396:332 aspect ratio of Image 1.

In Image 1 simplify ONLY the mist around and below the spirit, and clarify the existing point where mist reaches the foreground shield's rim. Keep the same ghost face at x≈40%, y≈25%, tattered vapor around it, hall arches, warm torch at right, black shadows, and the same curved fragment of round wooden shield with bronze rim in the lower right. The wielder is fully outside the frame. Keep the shield's contour, size, positions and angle, continuous rim, rivets, and darkness. Preserve their perspective and framing with no new equipment, body, hands, or emblems.

Reduce the large bright ornamental circular loop in the lower-left half into diffuse darker vapor close to the core of the spirit, with no round loop. Dissolve the thin isolated tendril in the upper-right around the torch into faint atmospheric haze. In the LOWER half create ONE clean asymmetrical, softly curling, olive-gray volume of smoke beginning in the body's shroud and reaching diagonally downward to the existing rim at approximately x=80%, y=79%. Give it a soft tapered trajectory with one continuous direction, slightly separated from the floor by local values, easy to follow at 99×78 pixel card size. Let wisps disperse subtly just across the lip of the shield at that single point. Add a tiny soft edge light to about 5% of the shield rim at the contact so it is legible, warm bronze under dim green reflection. This is smoke brushing the rim, with no sparks, lightning, holes, scratches, neon outlines, harsh magical ribbons, extra tentacles, or new action. The rest of the ghost remains surrounded by a quiet diffuse protective shroud. Keep the original controlled painterly realism, face expression and identity, restrained green-brown palette, soft background and selective detail. No typography or UI.
```
