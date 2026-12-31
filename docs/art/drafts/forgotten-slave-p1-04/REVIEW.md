# ART-P1-04 — Забутий Раб

Перший кандидат для погодження — `portrait-v01.png`. Джерело — попередній ігровий `enemy_forgotten_slave.webp`. Інструмент — вбудований OpenAI ImageGen. Точну модель, seed і окрему ліцензію інструмент не повідомив.

| Критерій | Оцінка | Спостереження |
|---|---:|---|
| Кисті та анатомія | 9/10 | На кожній руці видно великий і чотири інші пальці. Кисті простежуються до різних плечей, пальці відділені від ободів кайданів. Приховані частини суглобів не оцінювалися. |
| Стиль, матеріали та світло | 8/10 | Коричнево-оливкова палітра й м’яке тло збережені. Шкіра та метал деталізованіші за оригінал. |
| Композиція й відповідність джерелу | 7/10 | Збережені квадратний кадр і жест. Поза кистей, риси обличчя, складки та форма ланцюгів змінилися. |
| Відображення в бойовому HUD | — | Потребує перевірки перед інтеграцією. |

На повному кадрі й на кистях окремо звірено кількість пальців, їхній зв’язок із долонями та положення відносно зап’ясть. Зміни поза кистями підтверджені порівнянням із джерелом. Рекомендація для інтеграції — **REVISION REQUIRED**, якщо потрібна суто локальна правка. Рішення власника очікується.

## Повторна правка v02

Кандидат `portrait-v02.png` створено вбудованим OpenAI ImageGen на основі v01. За зауваженням власника перероблено ліву кисть праворуч від глядача. Кисть більш розкрита. Мізинець найкоротший і плавно згинається в напрямку безіменного пальця. Візуально простежено по п’ять окремих пальців на кожній кисті та зв’язок кистей із відповідними зап’ястками. Власник обрав інший напрям для наступної версії.

> Edit the supplied existing fantasy portrait, changing only the character's LEFT hand (the SMALLER hand in the lower RIGHT of the image). Rebuild that single hand in a slightly relaxed reaching pose with the dorsal side visible, existing wrist and cuff fixed. Exactly five distinct fingertips: one thumb opposed from its proper base, then four fingers in a continuous row of knuckles. The pinky is the SHORTEST finger on the outer edge next to the ring finger; let it point in the same general direction as the ring finger, with shallow natural inward flexion, a continuous taper and aligned phalanges. Remove the current abrupt sideways bend at the last digit. Use slightly more open spacing so all four fingers and thumb remain countable. Retain the skin tone, muted painterly lighting and foreshortening. Preserve the full square composition, opposite hand, face, body, background, shackles and chains. No labels.

## Варіант v03 за формою правої кисті

[Варіант v03](portrait-v03.png) створено вбудованим OpenAI ImageGen з v02. Права кисть слугувала зразком для дзеркального силуету лівої. Ліва кисть менша й нижча в кадрі. Згини пальців відрізняються, на кожній кисті видно п’ять кінчиків. Власник погодив цей варіант.

Портрет інтегровано за чинним шляхом `game/assets/art/catacombs/overgrown/enemy_forgotten_slave.webp`. PNG пропорційно зменшено фільтром Lanczos до 310 × 310 і збережено у WebP без втрат. SHA-256 ігрового WebP — `6a8498804f140a8426e7a4572ab690e1a32f63be2ee96917ab55077db7181de5`.

У Godot 4.7 перевірено прив’язку текстури та кадрування на бойовій сцені. Обидві кисті й обличчя видно в рамці при 1280 × 720 українською в OpenGL і при 1920 × 1080 англійською у Forward+. Production F пройшов 614 перевірок, Enemy Intro MVP — 78. Загальний MVP повідомив про один збій із 436 перевірок у сценарії заміни карт.

Чотири повторні штатні прогони MVP із попереднім портретом пройшли по 436 перевірок. Діагностичний прогін із новим портретом пройшов 436 перевірок і підтвердив, що сценарій заміни карт використовує портрет Кістяного Пса.

> Precise local edit of attached portrait. Replace only the small LEFT hand on viewer RIGHT. Use the existing large RIGHT hand on viewer LEFT as an explicit shape source: first horizontally mirror its whole silhouette, including the same semi-curled reaching gesture and arrangement of a separate opposing thumb and four arched fingers. Scale the mirrored hand down to about 70–75% of the source's visible size so it fits the more distant existing wrist inside its cuff, keeping it on the lower right. Adjust only two finger poses subtly: curl the index tip a little less and draw the little finger slightly closer to the ring finger with smooth natural joint angles. Five separate readable fingertips per hand. The resulting left hand must visibly echo the raised curved claw-like gesture of the right, with fingertips hooking naturally toward the palm. It must have that mirrored curled silhouette, not the current flat downward open hand. Match existing shadows and distance. Keep the source right hand, face, clothing, cuff, chains, background and square composition as supplied.

## Запит до ImageGen для v01

> Precise local edit of this exact existing square dark-fantasy painted game portrait. Return the full square image with identical framing and every existing element preserved including face, eyes, hair, cloak, limbs, iron manacles, hanging chains, muted browns, light, and background arches. Correct only the anatomy of the two bare reaching hands, especially the character's LEFT hand on viewer-right. On each hand ensure exactly FIVE separately readable digits with distinct fingertips and anatomically connected bases: one opposable thumb emerging separately from the thumb pad and four articulated fingers (index, middle, ring, little) emerging from separate knuckles. Keep the existing reaching/clawing gestures, wrist angle and scale: the viewer-right hand is smaller and lower and curls inward. Give its little finger a clear silhouette in front of the dark cloak, separate from the ring finger and cuff. Preserve the nearer viewer-left hand's gesture and make its five digits independently countable. The hands must remain integrated with the original muted painterly skin, shadow, and brushwork. No other edits, no annotations, no text.
