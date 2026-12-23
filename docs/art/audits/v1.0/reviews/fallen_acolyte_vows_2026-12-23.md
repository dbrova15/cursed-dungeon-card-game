# Падший Послушник · три наміри зі світлішою млою

23 грудня 2026 року · огляд Codex. Власник погодив три нові ілюстрації після уточнення яскравості мли. Під час роботи зіставлено портрет Послушника, старі WebP, перші макети й остаточну пробу.

## Перевірка ілюстрацій

Застосовано [Art Direction](../../../Cursed_Dungeon_Art_Direction_v1.0.md) та [Art Quality Control](../../../Cursed_Dungeon_Art_Quality_Control_v1.0.md). Переглянуто повні кадри, збільшення кистей і контакту з наплічником, а також ігрові рамки у масштабах 1× і 2×.

| Карта | Висновок |
|---|---|
| Прикриття обітом | Світліша мла перед долонею читається як заслін. Збережено м’який край і видимий медальйон. |
| Непорушний обіт | Світлі шари мли огортають плечі, груди та передпліччя. Між долонями збережено спокійніший тон. Частина пальців прихована ракурсом. |
| Проклятий обіт | Світліший вузький шлейф доходить до наплічника й огинає його обід. Площини й перекриття видимих лат узгоджені з ракурсом. |

**QC — APPROVED WITH MINOR ISSUES.** Окремі просвіти між шарами мли та контакт із ободом краще видно у збільшенні (CONFIRMED, MINOR). Приховані фаланги й невидимі краї обладунку за цим ракурсом не перевірені. Власник погодив готові макети й авторизував інтеграцію.

## Ігрові файли й архів

Три чинні файли замінено lossless WebP. Параметри імпорту й UID збережено. `RunScreen.tscn`, `Interface/HUD/Intent/Picture`, та записи «Наміри» у каталозі використовують ті самі ілюстрації. Перевірено d6 = 2, 4 і 5. Ефекти дій не змінювались.

| Карта | Розмір | SHA-256 нового WebP |
|---|---|---|
| [Прикриття обітом](../../../../../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_vow_guard.webp) | 480 × 400 | `9c67d32193f66c17becfbfee45289f28e55293d768c3d6fe85dfc8bc006b7d40` |
| [Непорушний обіт](../../../../../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.d.webp) | 396 × 332 | `4f56d0a644715da9deee0d2326c7e8c9904b72334f7f70deee4b0063bc4ad38e` |
| [Проклятий обіт](../../../../../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.e.webp) | 396 × 332 | `044128d5d262dd6221b1d8533a850e8d4963745b5544acabe6ce8863e045e070` |

[Попередні ілюстрації в архіві](../../../archive/catacombs/overgrown/2026-12-23-fallen-acolyte/README.md). Три попередні WebP збережено побайтово й перевірено за SHA-256.

У Godot 4.7.2 пройшли 614 перевірок ProductionF, 622 перевірки RulesCatalog і 13 цільових перевірок бою та каталогу. Під час зйомки добірки у Forward+ пройшли ще 39 перевірок, зокрема перевірка пікселів трьох затверджених текстур після імпорту.

## Походження

OpenAI ImageGen. Перші макети спиралися на чинні ілюстрації й портрет Послушника, у другій пробі освітлено млу. Майстри PNG і всі проміжні варіанти залишено поза грою. Модель, seed та окрему ліцензію інструмент не повідомив.

### Запити світлішої проби

#### Прикриття обітом

```text
Use case: precise-object-edit, targeted pigment and brightness correction for existing painterly card art. The single supplied image is the EXACT edit target. Return the complete full-bleed painting, same crop and aspect ratio, no text or frame. Relight only the ALREADY PRESENT magical vapor so it is visibly lighter in a 99-pixel thumbnail. Lift the fog's midtones approximately 30 to 40 percent and use a light muted gray-olive / sage-green tint with pale olive reflections. The rest of the underlying painting is locked. Do not change the overall exposure, candles, background, face, body, hands, digits, medal, cloth, or equipment. Preserve the existing shape, route, softness, opacity falloff and breakup of the smoke. Do not add fog where the image is clear. More visible edges and interior volumes, still diffuse and softly shaded; no neon hues, bright yellow, harsh outline, sparks, white magical glow, solid shield, ribbons or extra wisps.
For Vow Cover, increase brightness of the broad existing defensive mist in front of the palm, especially in the center and its irregular right volume. Keep the dissolved edge and rounded smoke form, never a continuous traced perimeter. Keep hand and medallion visible through the haze.
```

#### Непорушний обіт

```text
Use case: precise-object-edit, targeted pigment and brightness correction for existing painterly card art. The single supplied image is the EXACT edit target. Return the complete full-bleed painting, same crop and aspect ratio, no text or frame. Relight only the ALREADY PRESENT magical vapor so it is visibly lighter in a 99-pixel thumbnail. Lift the fog's midtones approximately 30 to 40 percent and use a light muted gray-olive / sage-green tint with pale olive reflections. The rest of the underlying painting is locked. Do not change the overall exposure, candles, background, face, body, hands, digits, medal, cloth, or equipment. Preserve the existing shape, route, softness, opacity falloff and breakup of the smoke. Do not add fog where the image is clear. More visible edges and interior volumes, still diffuse and softly shaded; no neon hues, bright yellow, harsh outline, sparks, white magical glow, solid shield, ribbons or extra wisps.
For Unbroken Vow, lighten the EXISTING layered fog over the shoulders, across the upper chest and wrapping below the forearms. Make the shoulder bands most visible against the dark cloak; keep the quiet center between the palms and the soft low fog around the knees. No ball or glow between the hands.
```

#### Проклятий обіт

```text
Use case: precise-object-edit, targeted pigment and brightness correction for existing painterly card art. The single supplied image is the EXACT edit target. Return the complete full-bleed painting, same crop and aspect ratio, no text or frame. Relight only the ALREADY PRESENT magical vapor so it is visibly lighter in a 99-pixel thumbnail. Lift the fog's midtones approximately 30 to 40 percent and use a light muted gray-olive / sage-green tint with pale olive reflections. The rest of the underlying painting is locked. Do not change the overall exposure, candles, background, face, body, hands, digits, medal, cloth, or equipment. Preserve the existing shape, route, softness, opacity falloff and breakup of the smoke. Do not add fog where the image is clear. More visible edges and interior volumes, still diffuse and softly shaded; no neon hues, bright yellow, harsh outline, sparks, white magical glow, solid shield, ribbons or extra wisps.
For Cursed Vow, lighten the entire existing narrow smoke trail from palm to pauldron and give the existing curl over the raised shoulder rim a slightly stronger pale moss highlight. Preserve the original armor and clothing exactly. Keep its narrower dimensions, no new branches or counter-effect.
```
