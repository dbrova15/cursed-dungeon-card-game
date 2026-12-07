# rest

- Дата огляду — 2026-12-03.
- Файл — `game/assets/art/catacombs/overgrown/rest.webp`.
- Тип і використання — Витратні предмети. `game/data/content/rewards.json#rest → RunRewardCards.add_reward → BattleCard.show_card`.
- Стандарт — Art Direction і Art Quality Control v1.0. Масштаби та умови огляду — Окрема мініатюра, повний кадр і збільшена ділянка; Кадр Godot Forward+.
- Докази — [Доказ 1](../evidence/720-reward-02.jpg).
- Генератор, seed і вихідний бриф — дані для цього арту в аудиті не встановлено.

## Оцінки

| Критерій | Бал із 10 |
| --- | --- |
| Стиль | 7 |
| Анатомія | N/A |
| Матеріали | 8 |
| Освітлення | 7 |
| Перспектива | 9 |
| Ієрархія деталей | 8 |
| Читабельність у грі | 7 |
| Загальна оцінка | 7 |

Візуальний шум — помірний у рідині.

## Знахідки

- **MAJOR · CONFIRMED.** Під назвою «Зілля Крові» в карті видно прозоро-бурштинову рідину зі світлими нитками. Схожий бурштиновий колір має Гірке Зілля, бордовий акцент тут є лише на тканині.
- **PROBABLE.** Невідомо, чи бурштиновий колір має окреме лорне пояснення.
- **UNVERIFIABLE/OBSCURED.** Задня частина колби і затичка під оправою.

## Що зберегти

Колба, тканина й металевий герб відділяють предмет від Гіркого Зілля.

## Корекція і приймання

Локальна корекція кольору рідини в Krita після звірки брифу. Лезо знову читається як сталь. Зілля впізнається за силуетом і підтвердженим кодом рідини.

Перевірка після правки — Рука, екран нагород, порівняння двох зіль при однаковому масштабі та кольорі тла.

Рекомендація — **REVISION REQUIRED**. Поточну технічну прив’язку встановлено в інвентарі. Художній випуск кандидата залежить від повторної перевірки та рішення власника. Пов’язане завдання — [ART-P2-02](../ART_CORRECTION_ROADMAP.md).

## «Відновлена кров» Іссари · 7 грудня 2026 року

**Фінальне виконання знака Іссари «Відновлена кров» для «Зілля Крові» — золоте нанесення на склі флакона.** Власник затвердив виконання знака й ілюстрацію картки 7 грудня 2026 року.

На передню поверхню флакона додано «Відновлену кров», знак Іссари, Богині Живої Крові. Геометрію краплі, чотирьох внутрішніх вигинів і чотирипроменевої зірки відтворено з `images/08_issara_simple.png` в авторському каталозі [`pantheon_symbols_final.zip`](../../../references/pantheon_symbols_final.zip). [Пантеон богів](https://app.notion.com/p/42d0a9f1388881efb573c0e93a25d169)

Золоте нанесення розташовано між рівнем рідини й металевою оправою. Теплу палітру взято з локальної проби ImageGen, а точний контур накладено з еталона з легкою поправкою на кривизну скла. Модель і seed інструмент не повідомив. [Ігровий WebP без втрат · 309 × 331](../../../../../game/assets/art/catacombs/overgrown/rest.webp)

SHA-256 затвердженого WebP — `5c0fda0c6bf893982494a3baac73ea8ca159ac75460a1086b00d530cff877102`.

| Критерій | Оцінка | Спостереження |
| --- | ---: | --- |
| Геометрія й читабельність | 9/10 | Крапля зі зіркою читається на темно-червоній рідині. |
| Матеріал і світло | 9/10 | Теплий металевий відтінок узгоджено з оправою. Скло видно в проміжках між лініями. |
| Локальність | 10/10 | Пікселі поза локальною ділянкою нанесення збігаються з попереднім WebP. |

Рекомендація QC для цього варіанта — **APPROVED**. У Godot Forward Plus оглянуто картку у вікні нагород українською й англійською при 1280 × 720 і 1920 × 1080. По 12 цільових перевірок на кожній роздільності та 300 перевірок MVP пройшли без помилок.

### Промпт проби матеріалу

```text
Targeted art edit donor for the first image, a medieval dark-fantasy blood potion bottle. The second image provides the exact geometry of Issara's symbol; use its teardrop outline, four separate inward curved strokes and central four-point star as a small antique muted gold engraving or gilded line inlay on the FRONT of the original curved dark red glass. Center it horizontally, between the visible top of the dark red liquid and the upper tip of the ornate bottom bronze mount, as if the shallow marking were on the glass. About one quarter of the flask body's width, clear warm gilded lines with restrained specular edges, red glass visible in all open spaces, no added label or medallion. Match the first image's warm raking light. Precisely preserve the first image's bottle outline, dark wine-red contents, liquid line, all existing reflections, top bronze cap, red fabric, bottom ornament, shadows, background, framing and crop. No writing, extra decoration or glow. Deliver the same slightly portrait aspect ratio. This provides matching aged-gold material for a local, precisely masked composite.
```
