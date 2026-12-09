# Сцена 09 «Останній заклик короля». Правий прапор біля колони

8 грудня 2026 року автор погодив локальну правку і вибрав цей кадр для PDF. [Кадр 1920 × 1080](../../illustrations/prologue_09_kings_last_call.png) · [Збільшений фрагмент](banner_clearance_v001_detail.jpg) · [Майстер 1672 × 941](banner_clearance_v001_master.png)

На фрагменті, який надіслав автор, верхній виступ колони перекривав синє поле, а нижче край полотна різко обривав контур каменю. Край правого прапора відсунуто праворуч. Відновлено праві краї двох кам’яних виступів і вузьку ділянку кладки між ними та тканиною. Під відновленим кутом полотнища видно м’яку тінь від підгину. [Попередній погоджений майстер](../../source/09_background_hilt_removed.png)

## Художня перевірка

Переглянуто повний кадр, мініатюру 512 × 288 і фрагмент у чотирикратному збільшенні. Перекриття тканини та каменю у вихідному кадрі підтверджено на збільшенні. [Художній напрям](../../../Cursed_Dungeon_Art_Direction_v1.0.md) · [Критерії перевірки](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md)

| Критерій | Оцінка | Спостереження |
| --- | --- | --- |
| Архітектура й глибина | 9/10 | Вузька смуга кладки відділяє капітель, нижній виступ і стовбур колони від полотна. |
| Тканина і перспектива | 9/10 | Лівий край висить рівно. Нижній підгин здіймається праворуч за попереднім напрямом. Різниця висоти підгину в чотирьох точках майстра становить 0–2 пікселі. |
| Світло й матеріал | 9/10 | Теплі напівтони каменю й м’яка тінь уздовж тканини читаються в олійній манері кадру. |
| Локальність і формат | 10/10 | У майстрі змінено 14 483 пікселі у верхньому правому куті. Пікселі обох інших прапорів, персонажів і золотої смуги збігаються з погодженим кадром. Експорт містить профіль sRGB. |

Рекомендація художньої перевірки — **APPROVED** для статичного кадру. Верхнє кріплення й правий край прапора за межами кадру. Вбудована ілюстрація на сторінці 09 піксельно збігається з погодженим PNG і має той самий профіль sRGB. Перевірено переходи за всіма 12 закладками й піксельний збіг рендерів решти 11 сторінок із попереднім PDF. [Ілюстрація в комплекті](../../illustrations/prologue_09_kings_last_call.png) · [Альбом PDF](../../Cursed_Dungeon_Prologue_v2.1.pdf)

## Вихідні матеріали

Вбудований ImageGen виконав ретуш верхнього правого кута. Форму колони звірено з попереднім майстром двору. У погоджений майстер перенесено ділянку з виправленим краєм прапора й сусіднім каменем. Модель і seed інструмент не повідомив. [Зразок кам’яної колони](../../source/09_court_cloth.png)

| Матеріал | SHA-256 |
| --- | --- |
| Ретуш ImageGen | `6688fbacf3ab60bba6dbd1be7eed50ae89c8a12efb964c1d6224272ee9d41fc8` |
| Майстер | `edecea482a9aa885ea06cfbd1177267367b8d5846f27cfbaac2ef98d12878501` |
| Погоджений кадр | `a6cddf2c0639ed08673b8c4100871a24cf3282bae82254f9accc2ced708c0403` |
| Збільшений фрагмент | `9817035f4c4424ed911088385482ea6c4dd7529d534e8671eec05c5b16c20c2f` |

<details>
<summary>Запит до ImageGen</summary>

Precisely retouch Image 1, the 4:3 upper-right crop of a medieval courtyard illustration painted in oils. Keep its exact crop, proportions, light, and coordinates. Image 2 shows a tighter view of the same stone column in an earlier version. Use that only to understand the shape of the stone shaft and its two projecting ledges; ignore the damaged fabric in Image 2.

Change just the contact between the rightmost blue banner and the stone column. In Image 1 the top ledge sticks into the blue and lower down the blue cuts across the stone. Resolve this by hanging the banner a little to the right of the column, on the flat wall. Paint a small continuous strip of warm wall or receding stone shadow between the column's outer silhouette and the banner's left hem. Even the outermost corner of the projecting stone capital should have a visible sliver of wall before the hanging fabric begins. Restore the missing right sides of the ledges and the shaft naturally with the existing chipped sandstone and soft oil strokes. Keep their existing height, thickness, position, and light, and avoid actually touching the cloth. The banner's clean left hem should read as one almost vertical line, with small variations from the weight of the fabric, and it should cast a restrained soft shadow to the wall just behind it.

On the 1152×864 first crop, the correction is near its top right. The current capital reaches around x=890 at y≈140. Aim for the new blue left edge near x=928–944, with that edge reaching the existing slanted lower hem near y≈580–590. Preserve the slant and level of the bottom hem, the visible old-gold vertical stripe at the right frame edge, the dark muted slate-blue color, rectangular cut, and broad cloth folds. Keep the existing location cropped at the top and right as in Image 1. Do not reveal or add hardware, tassels, trim, text, or a decorative outline. Do not change the arched doorway, the wizard, the rest of the stonework, or the size, lighting, and framing of the image. Keep the change local, in the controlled painterly oil style.

</details>
