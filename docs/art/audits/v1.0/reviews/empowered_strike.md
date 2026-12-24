# empowered_strike

## «Посилений Удар» з канонічною рукавицею · 22 грудня 2026 року

Власник затвердив [цей оригінал](../evidence/empowered-strike-gauntlet.png) з широким наручем, кистю ближче до гарди й вирівняною гардою. Перевірив Codex за Art Direction та Art Quality Control v1.0 з урахуванням [еталона Вартового](../../../references/README.md#латна-рукавиця-вартового).

| Критерій | Бал із 10 | Результат |
|---|---:|---|
| Стиль і деталі | 9 | Силует меча домінує. Тонкий кант відділяє обидві сталеві пластини від суміжних деталей. |
| Композиція та інтерфейс | 9 | Навершя, кисть і вістря видно в руці, у нагородах і каталозі за обох роздільностей. |
| Анатомія та хват | 9 | Чотири зігнуті пальці охоплюють обмотку, біля гарди видно сегмент великого пальця. Долоню та контакт прихованих фаланг перевірити неможливо. |
| Обладунок і меч | 9 | Суцільна пластина над кісточками та тильна пластина зберегли форму. Гарда поперечна до осі леза й руків’я. |
| Перспектива | 9 | Грані сходяться до вістря. Центр гарди й навершя продовжують вісь. |
| Матеріал і світло | 9 | Теплий кант відділяє сталь від шкіри, на лезі читаються обидві грані. |
| Ефекти | 9 | Червоні розряди видно навколо клинка. Контур і центральний відблиск залишаються виразними. |
| Технічна готовність | 10 | Статичну ілюстрацію імпортовано й перевірено в інтерфейсі. Анімація не передбачена. |

**Рекомендація QC — APPROVED.** Затвердження власника отримано окремо. Виправлень для статичної карти не потрібно. Історичний огляд нижче стосується попереднього зображення.

### Інтеграція й перевірка

[WebP у грі](../../../../../game/assets/art/catacombs/overgrown/empowered_strike.webp) збережено без втрат після пропорційного зменшення з 1299 × 1211 до 309 × 288 за допомогою Lanczos. Ідентифікатор `empowered_strike`, шлях, параметри імпорту, кадрування та ефект збережено.

У тимчасовій копії проєкту Godot 4.7.2 Forward+ на віртуальному екрані при 1280 × 720 і 1920 × 1080 перевірено руку, нагороду `blade` і каталог. Вони використовують ту саму текстуру. RGB вузла `Picture` збігається зі зменшеним оригіналом. Після повернення до меню перевірка завершилась коректно. Пройдено 614 перевірок Production F і 622 перевірки правил і каталогу.

### Походження

Вбудований OpenAI ImageGen і локальне суміщення шарів у Godot. Використано раніше погоджені наруч, хват і гарду Вартового. Обидві пластини перенесено разом на 19 пікселів праворуч і 18 угору без зміни форми. Версія моделі та seed невідомі. Окремих ліцензійних даних генератор не надав.

<details>
<summary>Запит до генератора для фінальної корекції</summary>

```text
Use case: precise-object-edit. Produce one beautiful finished painted close-up by retouching the FIRST image in place. IMAGE 1 is a registered layout guide for a medieval dark fantasy card and already has the exact final pose, spacing and sword geometry. IMAGE 2 is a design reference for the guard only. IMAGE 3 is an earlier detail only to show how to finish the initially cut-off red sleeve and outermost left edge of the forearm and match the amber highlights. Do not copy its old wrist position or old oblique crossguard.
Polish the collage joins in IMAGE 1. Work like a careful art restorer. Keep every object in its exact current position on the canvas of image 1. Reconstruct the very far left margin where the red textile enters from offscreen. Remove the kink or chevron at the far left on the cloth and the lower bronze trim of the wide forearm, continue their natural curved sweep smoothly to the left border. Preserve the wide flared forearm, its central ridge, dark forged steel material and its wrist joint. Clean up the dark angular patches in the wine-black background near the crossguard and thumb and finish the join between the crossguard and blade. Give the guard warm antique bronze, double rim, a gleaming diamond center facet, translucent red bounce and warm highlights on the top facets. It must have the same symmetrical flared quillons extending equally, EXACTLY PERPENDICULAR to the sword axis, as laid out in Image 1. The sword runs from bottom-left to upper-right. One straight unbroken longitudinal axis through steel blade, crossguard center, both parts of the dark brown leather wrap and rounded pommel. Leave the slim strip of leather visible above the fist, two or three turns of wrap there, and the longer portion below the fist. Fix the little join on the leather, use closely spaced consistent wrap turns down to the pommel. Gentle dark contact shadows, no detached finger. Preserve the pose and silhouette of the armored thumb next to the guard.
Preserve the plated hand and fingers EXACTLY. The SINGLE knuckle bridge with four round bosses and the broad, ridged dorsal hand plate are both solid forged pieces. Preserve their boundaries, gold trim, curvature, scale, lighting, rigid shape and orientation. No warping, no extra fingers. Do not alter framing, zoom, design or layout. Keep the original soft dark maroon backdrop and crimson energy entering at top right, same palette and same controlled painterly realism, no lettering or UI. One unframed image matching image 1 (1040 x 1092 aspect ratio) including the same intentional cropping of the blade on the right.
```

</details>

---

## Попередня ілюстрація · історичний огляд

- Дата огляду — 2026-12-03.
- Файл — `game/assets/art/catacombs/overgrown/empowered_strike.webp`.
- Тип і використання — Карти атаки. `game/data/content/cards.json#empowered_strike → HUD.display_hand; UI підготовки/вибору → BattleCard.show_card; game/data/content/rewards.json#blade → RunRewardCards.add_reward`.
- Стандарт — Art Direction і Art Quality Control v1.0. Масштаби та умови огляду — Окрема мініатюра, повний кадр і збільшена ділянка; Кадр Godot Forward+.
- Докази — [Доказ 1](../evidence/720-reward-01.jpg).
- Генератор, seed і вихідний бриф — дані для цього арту в аудиті не встановлено.

## Оцінки

| Критерій | Бал із 10 |
| --- | --- |
| Стиль | 6 |
| Анатомія | 8 |
| Матеріали | 8 |
| Освітлення | 7 |
| Перспектива | 8 |
| Ієрархія деталей | 6 |
| Читабельність у грі | 8 |
| Загальна оцінка | 7 |

Візуальний шум — високий у центрі.

## Знахідки

- **MAJOR · CONFIRMED.** По всій довжині клинка червоні нитки й світлі контури затьмарюють метал. Серед атак це найяскравіший ефект і він лишається домінантним у нагороді.

- **UNVERIFIABLE/OBSCURED.** Тильний контакт пальців перекритий рукояттю.

## Що зберегти

Бронзова гарда, сталева рукавиця та діагональ зберігають спорідненість з Ударом.

## Корекція і приймання

Локальне AI-редагування світла й матеріалу. Лезо знову читається як сталь. Зілля впізнається за силуетом і підтвердженим кодом рідини.

Перевірка після правки — Рука, екран нагород, порівняння двох зіль при однаковому масштабі та кольорі тла.

Рекомендація — **REVISION REQUIRED**. Поточну технічну прив’язку встановлено в інвентарі. Художній випуск кандидата залежить від повторної перевірки та рішення власника. Пов’язане завдання — [ART-P2-02](../ART_CORRECTION_ROADMAP.md).

[Промпт локальної корекції англійською](../correction_prompts/empowered_strike.txt)
