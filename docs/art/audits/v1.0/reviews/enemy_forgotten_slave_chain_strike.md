# enemy_forgotten_slave_chain_strike

## Повторний огляд від 23 грудня 2026 року

23 грудня 2026 року · огляд Codex · `enemy_forgotten_slave_chain_strike`

Власник погодив четверту версію [ілюстрації другого наміру](../../../../../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_chain_strike.webp). Ближня права рука тримає ланцюг, закріплений на кайданах. Дальня ліва кисть повернута долонним боком до глядача. У попередній версії показано тильний бік кулака, і дві кисті читалися надто схоже.

### Художня перевірка

Використано [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Переглянуто ілюстрацію 1374 × 1145, збільшення обох кистей та область карти 99 × 83.

| Критерій | Бал із 10 | Спостереження |
|---|---:|---|
| Стиль і деталізація | 9,3 | Приглушені арки та імла відділяють силует від тла. |
| Композиція | 9,4 | Дуга ланцюга, обірваний кінець і обидві кисті в межах рамки. |
| Анатомія та взаємодія | 9,4 | Долонний бік лівого кулака видно. Великий палець перекриває зігнутий вказівний. |
| Спорядження | 9,4 | Під правим кулаком видно ланцюг від вушка кайданів. Правий хват і дугу збережено. |
| Перспектива | 9,2 | Дальня кисть менша, передні ланки крупніші. |
| Світло та матеріали | 9,4 | Вузькі теплі відблиски на залізі. Дальня кисть затемнена. |
| Ефекти | 9,4 | Рух читається за дугою ланцюга й силуетом обірваної ланки. |
| Технічна готовність | 9,5 | Текстуру підігнано до попереднього розміру 480 × 400 без зміни пропорцій. |

**Висновок QC — APPROVED WITH MINOR ISSUES.** Поворот кулака видно в мініатюрі, анатомічні деталі пальців розрізняються на збільшенні (CONFIRMED, MINOR). Дальній лікоть і частина плеча закриті тканиною (UNVERIFIABLE). Власник погодив показаний результат.

### Технічна перевірка

Файл WebP замінено за чинним шляхом. Параметри імпорту й UID `uid://dfbrw56q6krb7` збережено. Декодований WebP після імпорту у Godot 4.7.2 збігається з підготовленою текстурою. У `RunScreen.tscn` цю текстуру отримує `Interface/HUD/Intent/Picture` при другому намірі Забутого Раба. Той самий ресурс показано в категорії «Наміри» каталогу. Дія завдає 8 шкоди одним ударом.

Пройшли 614 перевірок ProductionF, 622 перевірки RulesCatalog і 9 цільових перевірок без графічного вікна. У Forward+ пройшло ще по 12 перевірок при 1280 × 720 і 1920 × 1080. Переглянуто кадри бою й каталогу в обох розмірах.

### Походження

Локальна правка OpenAI ImageGen з третього макета, створеного з матеріалів проєкту. Оригінал і збільшення передавались як джерело й орієнтир відповідно. Точну модель, seed та окрему ліцензію інструмент не надав. Майстер PNG збережено поза грою.

| Файл | SHA-256 |
|---|---|
| Попередній WebP | `0f388d1ea04b635869ca478db6c2d376076fab993d27dc5544d0ec9941aca02e` |
| Погоджений PNG | `374ccb9c580217786b4c653eb0b2785944e34647e2acc307b0ae38a850ccb60e` |
| Ігровий WebP | `ae3fbf198f761a954f6965bdf48779fc3d8ccb8dfbe99894b342b7dcee082b51` |

#### Запит на поворот кисті

```text
Use case: precise-object-edit. A small local edit for the existing dark-fantasy card painting “Chain Strike”. Input Image 1: whole painting, edit target and exact framing. Input Image 2: magnified detail of the small far fist, for locating the edit only. Return the complete painting, unframed, with Image 1's crop and aspect ratio.

Rotate ONLY the small FAR LEFT fist next to the prisoner's ribs (roughly x=29–35%, y=45–56%). The visible surface MUST change in a clear way: now show the PALMAR side of the closed left fist to the camera, like seeing the curled fingers from inside a hand, at a slight three-quarter angle. The wrist still enters from image-left; the fist still projects to image-right. Rotate through the forearm axis with a believable wrist transition. Keep it a natural compact closed fist, no object held in this hand. Main evidence of the rotation: from the camera you can see the short palm creases and the soft pads of the curled fingers folding back toward the palm, with a single clearly separate thumb crossing the curled index and middle fingers diagonally. At this palm-facing left-hand angle the base of the thumb is at the UPPER edge of the hand, the little-finger side is LOWER. Show an anatomically plausible left thenar eminence near the upper wrist, a short bent thumb that rests across two fingers, and four separate curled fingers. The thumb originates from the side of the palm, never from the wrist's edge. Keep each finger rooted in the palm with aligned joints and expected natural occlusion. Do not show the smooth back-of-hand plane, a row of exterior knuckle peaks, or prominent extensor tendons in this small hand. An obvious flip of the visible side, not a minor outline or lighting tweak. Maintain human scale, the wrist close to the ribs, the worn iron cuff, the short hanging chain, original dim colour and handling. There is only one left fist in the edited region.

All other content is locked to Image 1, especially the foreground RIGHT fist outdoors of the edit area, extended right arm, chain geometry and connection to its cuff, clothing, face, silhouette, backdrop, lighting, colour and composition. No new objects, text or UI. This is a tiny anatomical repaint within the full painterly image.
```

## Первинний огляд від 3 грудня 2026 року

- Дата огляду — 2026-12-03.
- Файл — `game/assets/art/catacombs/overgrown/enemy_forgotten_slave_chain_strike.webp`.
- Тип і використання — Наміри ворогів. `game/data/content/enemies.json#enemy_forgotten_slave/actions/1 → EnemyIntent → HUD.intent_art_id → карта наміру й ArenaPlay.resolve_localized`.
- Стандарт — Art Direction і Art Quality Control v1.0. Масштаби та умови огляду — Окрема мініатюра, повний кадр і збільшена ділянка; Кадр Godot Forward+.
- Докази — [Доказ 1](../evidence/720-enemies.jpg), [Доказ 2](../evidence/source-defect-crops.jpg) (фрагмент D).
- Генератор, seed і вихідний бриф — дані для цього арту в аудиті не встановлено.

### Оцінки

| Критерій | Бал із 10 |
| --- | --- |
| Стиль | 7 |
| Анатомія | 8 |
| Матеріали | 7 |
| Освітлення | 8 |
| Перспектива | 6 |
| Ієрархія деталей | 7 |
| Читабельність у грі | 7 |
| Загальна оцінка | 7 |

Візуальний шум — середній внизу.

### Знахідки

- **MAJOR · CONFIRMED.** У нижній лівій частині крайня велика ланка зливається з одягом. Різниця товщини від кисті до низу надто різка для читання одного предмета в карті.
- **PROBABLE.** Зміна масштабу може бути навмисною перспективою. Неперервність ланцюга біля тканини лишається сумнівною.
- **UNVERIFIABLE/OBSCURED.** Ступні та ділянка за тулубом поза кадром.

### Що зберегти

Профіль і замах рукою відрізняють дію від випадів кулаком. Кайдани й тканина впізнавані.

### Корекція і приймання

Масковане AI-редагування нижньої траєкторії ланцюга. Одна послідовна дуга ланок від руки з правдоподібним масштабом, чітко відділена від одягу.

Перевірка після правки — Огляд крупного плану переходу і тієї ж карти наміру, порівняння з Ривком Кайданами та портретом.

Рекомендація — **REVISION REQUIRED**. Поточну технічну прив’язку встановлено в інвентарі. Художній випуск кандидата залежить від повторної перевірки та рішення власника. Пов’язане завдання — [ART-P1-02](../ART_CORRECTION_ROADMAP.md).

[Промпт локальної корекції англійською](../correction_prompts/enemy_forgotten_slave_chain_strike.txt)
