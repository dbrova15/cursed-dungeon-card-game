# «Захист кайданами» · Забутий Раб

23 грудня 2026 року · огляд Codex · `enemy_forgotten_slave.intent.d`

Власник погодив [ілюстрацію четвертого наміру](../../../../../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.d.webp) після вирівнювання товщини ланок. У цьому кадрі ланцюг проходить від одного обруча через кулаки до іншого обруча. Посередині він натягнутий і зупиняє клинок Вартового. Це рішення для цієї карти. Портрет і решту намірів воно не змінює.

## Художня перевірка

Оцінка за [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Переглянуто повний кадр, збільшені фрагменти обох кистей, ланцюга й клинка, карту та каталог.

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Стиль і деталізація | 9 | Тепле бічне світло відділяє бранця від арок. |
| Композиція й читабельність | 9 | Обидва кріплення та вістря збережено в полі 99 × 83. |
| Анатомія й контакт | 9 | Великі пальці протиставлено зігнутим пальцям. Ланцюг натягнутий між кулаками. |
| Конструкція і тканина | 9,5 | Товщина металу візуально узгоджена на трьох ділянках. Видно отвори ланок і ребро клинка. Подерта туніка відповідає образу Раба. |
| Перспектива | 9 | У місцях вигину ланки природно повертаються. |
| Матеріали й світло | 9,5 | Відблиски на залізі відділяють його від тла. |
| Ефекти | 9 | Мала іскра позначає контакт із лезом. |
| Технічна готовність | 10 | Перевірено імпорт без втрат і обидва місця показу. |

**Рекомендація QC — APPROVED WITH MINOR ISSUES.** Погодження власника отримано 23.12.2026. Підтверджена особливість кадрування (MINOR) — вузькі поля зверху й знизу. Вони збережені за погодженим макетом, щоб умістити обидва кінці ланцюга. Ланки в кулаках, руків’я та гарда приховані чи за кадром, тож їхнє положення не перевірено.

## Інтеграція

Погоджений вміст 396 × 296 розміщено посередині WebP без втрат 396 × 332 із прозорими відступами по 18 пікселів. UID і параметри імпорту збережені. Кадрування решти карт не змінювалося.

У чистій копії проєкту Godot 4.7.2 імпортував текстуру. У Forward+ на віртуальному екрані при 1280 × 720 і 1920 × 1080 пройшли по 12 перевірок. У каталозі намірів і в бою завантажено ту саму текстуру. Видимі пікселі після імпорту збігаються із погодженим PNG. Характеристики четвертого наміру збережені — 6 блоку на наступний обмін, 0 шкоди. Production F пройшов 614 перевірок, «Правила й каталог» — 622.

## Походження

OpenAI ImageGen, дві послідовні правки погоджуваного зображення. Модель, seed та окремі відомості про ліцензію інструмент не надав. Майстер збережено поза ресурсами гри.

- Майстер PNG, 1450 × 1085, SHA-256 `c0ba31209cdcca3141e346d1dd55c571c6ca10511ce337e1267cbd82c7f86750`.
- Зразок PNG, 396 × 296, SHA-256 `7c5b8b0234f342d8908d666687df77f4692f6dc41dd75e19a5dab307a90cdf5c`.
- Ресурс WebP, SHA-256 `a8ec414ba1b0d3be44b956b7aa85935308bdcec275cd30a3c2b6ef25a9256bd6`.

### Запит для ланцюга

```text
Use case: precise-object-edit. Retouch the attached completed painting. Make ONE specific physical correction: give the entire iron chain exactly the same visual thickness and link size from wrist cuff to wrist cuff. Preserve this image and its exact landscape crop, color grading and details everywhere else.

Take the sturdy dark oval links in the taut span between his fists immediately left of the sword as the standard. The two short return sections look thinner in the reference. Thicken those smaller links, especially the curved return on the far right side of the picture, to match that central chain. The diameter of the round iron rod that each link is forged from should look identical everywhere. The oval outside length, outside width and opening sizes should also match for all face-on links. Imagine repeating the exact same master link, simply rotating it in 3D for each consecutive link. Keep the same dark patina, worn edges, and narrow amber highlights along all three visible stretches. Keep enough opening within each oval so the interlock remains readable. Do not make the central chain any heavier or enlarge the shackles.

Retain the existing routing of ONE continuous chain. Left of frame, links run from the attachment eye on the lower wrist cuff up under the little finger. The chain spans taut between the fists just behind the blade. Right of frame, medium heavy identical links curve down from the outside of the higher fist and back to the eyelet on that wrist cuff. Each end secured to the same cuff as in the reference. Keep both short loops fully visible. No loose tails, no disconnected fragments, no extra chain or rings. All links closed and interleaved, the visible rod gauge constant even as the chain curves.

Preserve the exact grips and hand anatomy with four curled fingers and one thumb on each hand, same fingers occluding the iron, same arms, wrists, face, eyes, pose and cloth. Keep exactly the same single straight double-edged steel blade, fine bright raised median ridge and pointed tip, angle, position and tiny contact sparks. No groove on the sword. Leave the background arches, warm side light, dark atmospheric shadows, ragged brown tunic and controlled painterly realism as in the input. Do not recompose, zoom in, crop off either attachment, or add text, border, labels or UI. Return just the full single painting.
```

### Запит для правої ділянки

```text
This is a tiny precision inpainting request for ONE region of this specific painting. Work only on the curved chain loop immediately to the RIGHT of the raised fist at the far RIGHT edge of the image (x=89%–98%, y=32%–51%). This little length of chain still looks like it is made of finer, lighter wire than the rest. Locally redraw just these six links with noticeably thicker iron. Increase the diameter of the round forged iron stock by about 25 percent there, to exactly match the heavy metal of the taut chain in the center of the image. Use the same strong dark silhouette and rounded, worn highlights as on the heavy link adjacent to the fist on its left. Make the side loop read as a heavy chain of the same gauge all the way down to its iron eye at the right wrist. The gaps inside the links must remain visible. Keep the curve and both attachment points. No dangling tails. Preserve the lighting and the original shade of the iron.
Freeze ALL other pixels of the illustration, including the entire central chain between the fists, the fingers and thumb of the gripping hands, the chain at the left wrist, both cuffs, clothing, face, hair, straight sword edge and tip and sparks. Keep the dark amber color grading and the exact 1450 x 1085 composition without cropping, zoom or new objects. Return the full rectangular illustration, no labels or text.
```
