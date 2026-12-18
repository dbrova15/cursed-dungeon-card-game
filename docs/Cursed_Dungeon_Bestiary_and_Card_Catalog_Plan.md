# Cursed Dungeon — план ілюстрованого бестіарію та каталогу карт

[Ілюстрований бестіарій та каталог карт](Cursed_Dungeon_Illustrated_Bestiary_and_Card_Catalog.md)

Пропозиція для першого видання — один наочний довідник «Забутих Катакомб» зі змістом і перехресними посиланнями. У кожній статті є **вбудована ілюстрація**, короткий опис, місце у світі та ігрова роль. Початкова версія — українською, з назвами й термінами з локалізації гри.

## Що увійде у видання

| Розділ | Що читач знайде |
| --- | --- |
| Бестіарій | Портрет істоти, зовнішність і поведінка, відоме походження, роль у катакомбах, бойові наміри та посилання на їхні карти. Бос має позначку про спойлери. |
| Карти героя й клятви | Ілюстрація, тип карти, спосіб отримання, вартість і ефект за наявності. Для прийомів, предметів або явищ — короткий опис того, що вони означають у світі. |
| Дії ворогів | Ілюстрація кожної дії, назва, короткий опис руху або прийому, умови й наслідки. Історія істоти залишається у статті бестіарію, на яку веде посилання. |
| Події | Ілюстрація місця, предмета або моменту зустрічі, обставини, доступні рішення й наслідки. Приховані результати позначаються як спойлери. |
| Нагороди | Окрема стаття для нагороди з власним ефектом. Якщо нагорода видає вже описану карту, її рядок в індексі веде до статті карти з ілюстрацією. |

Чинний набір, який завантажує гра, містить **6 істот, 30 ворожих дій, 7 подій, 20 карт, 1 клятву та 21 запис нагород**. У [реєстрі ілюстрацій](#реєстр-ілюстрацій) звірено весь набір і наведено чинний файл для кожного запису. [Реєстр гри](../game/bootstrap/Autoloads/Registry.gd) · [Дані підземелля](../game/data/dungeons/dungeon_demo_v13_1.json) · [Дані контенту](../game/data/content/) · [Українські тексти гри](../game/localization/uk.po)

## Шаблон статті

1. **Назва й тип.** Стабільний ID тримаємо в редакційному реєстрі, щоб звіряти статтю з грою після оновлень.
2. **Ілюстрація.** Вбудована поруч із текстом, із коротким альтернативним описом і посиланням на джерело.
3. **Що це.** Одне-два речення, за якими істоту, предмет, прийом або ситуацію можна впізнати.
4. **Історія і місце у світі.** Для істоти це відоме походження, поведінка й зв’язок із катакомбами. Для події — що привело до зустрічі та що герой знаходить. Для карти — звідки походить предмет, прийом або явище, якщо це відомо. Прогалини на кшталт невідомого автора щоденника фіксуємо як відкриті питання. Новий лор проходить авторське погодження.
5. **У грі.** Де зустрічається, що робить, які є умови або варіанти вибору. Деталі, які розкривають перебіг бою чи події, виносимо під явну позначку «Спойлер».
6. **Пов’язані записи.** Наприклад, істота → карти її дій, подія → нагорода, карта → джерело отримання.

## Пілотні записи й наявні ілюстрації

### Кістяний Пес · бестіарій

![Кістяний Пес у металевому нашийнику з ланцюгом](../game/assets/art/catacombs/overgrown/enemy_bone_hound.webp)

Ворог із кістяним тулубом і металевим нашийником. У бою використовує, зокрема, «Подвійний укус» і «Наскок». Для повної статті потрібно з’ясувати, що підтверджено про його походження та роль нашийника. [Дані ворога](../game/data/content/enemies.json)

### Скверна · карта

![Зеленуватий туман утворює знак Нервата під кам’яним склепінням](../game/assets/art/catacombs/overgrown/corruption.webp)

У прологу Скверна просочується крізь ослаблені печаті й отруює все живе. У бою карта займає місце в руці та не готується до розіграшу. Ілюстрація показує спотворений знак Нервата, утворений туманом. [Пролог](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md) · [Карта](../game/data/content/cards.json) · [Запис погодження ілюстрації](art/audits/v1.0/reviews/corruption.md)

### Забутий Щоденник · подія

![Відкритий щоденник зі знаком Скверни та начерком кам’яної арки](../game/assets/art/catacombs/overgrown/forgotten_diary.webp)

На камені лежить щоденник попереднього мандрівника з начерками катакомб і слідами Скверни. У повній статті варто коротко описати знахідку, а деталі читання й можливі наслідки подати під позначкою «Спойлер». [Текст події](../game/localization/uk.po) · [Запис погодження ілюстрації](art/audits/v1.0/reviews/forgotten_diary.md)

## Порядок підготовки

1. **Зафіксувати набір першого видання.** [Реєстр ілюстрацій](#реєстр-ілюстрацій) звірено за стабільними ID та поточними шляхами гри. У процесі підготовки статей доповнити його джерелами лору й записами погодження. [Прив’язки карт](../game/ui/BattleCard.gd) · [Прив’язки портретів](../game/ui/HUD.tscn) · [Завантаження ілюстрацій](../game/ui/CatacombArt.gd)
2. **Зібрати три повні пілотні статті.** На Кістяному Псі, Скверні та Забутому Щоденнику погодити довжину, тон, розміщення зображень і рівень розкриття сюжету. Перевірити, чи зручно перейти від істоти до її дій і від події до пов’язаної нагороди.
3. **Заповнити розділи й закрити прогалини в арті.** Почати з наявних погоджених ілюстрацій. Для відсутніх підготувати брифи із сюжетом кадру, композицією, призначенням, референсами й джерелом. Нові ілюстрації проходять художню перевірку в мініатюрі та у повному розмірі, після чого власник погоджує використання. [Художній стандарт](art/README.md) · [Критерії перевірки](art/Cursed_Dungeon_Art_Quality_Control_v1.0.md)
4. **Зібрати довідник і перевірити його як читач.** Робочий формат — Markdown у репозиторії з відносними посиланнями на ілюстрації. Звірити охоплення з реєстром, відкрити сторінки в попередньому перегляді, перевірити видимість арту, індекс, переходи, кадрування й позначки спойлерів.

**Критерій готовності.** Кожна стаття має опис, відомості про місце у світі, звірену ігрову роль і видиму ілюстрацію, погоджену для публікації. Невідомі деталі лору явно позначені, а статті без готового зображення залишаються в робочому реєстрі. Видання лишається чернеткою, доки всі заплановані статті не відповідають цим вимогам.

## Реєстр ілюстрацій

Звірено 19 грудня 2026 року для чинного демо v13.1-F. У реєстрі **87 позицій і 73 різні файли**. До підсумку входять 79 записів контенту, 6 портретів і 2 сорочки. Усі файли відкриваються, запасної текстури `stone.webp` серед позицій реєстру немає. Переглянуто всі 73 зображення на контактних аркушах і окремі композиції в оригінальному розмірі.

У каталозі повторно використовуємо чинне зображення за посиланням у кожному рядку. Для 14 активних нагород переходимо до статті відповідної карти. Решта 7 нагород мають власні зображення. 28 позицій у пулі нагород відповідають 21 унікальному ID, тому повтори не потребують додаткових ілюстрацій.

У картках використовуються назви з української локалізації. Стабільні ID у таблицях дають змогу звірити їх із грою. Для дій ворогів A–E ID має форму `<enemy_id>.intent.<a–e>`. Для A–C назва файлу задається полем `art_id`. Для D/E вона утворюється з ID дії. [Дані підземелля](../game/data/dungeons/dungeon_demo_v13_1.json) · [Українська локалізація](../game/localization/uk.po) · [Англійська локалізація](../game/localization/en.po) · [Інтеграція ілюстрацій v13.1-F](Cursed_Dungeon_v13.1-F_Integration_Report.md#ілюстрації-карт-v131-f)

В ізольованій копії проєкту у Godot 4.7 .NET пройшли **518 headless-перевірок** назв, прив’язок і розмірів ресурсів українською та англійською. Перевірка використала штатні функції карт і HUD, панель подій та відкриття лицьового боку нагород. Вигляд у графічному режимі й фінальній верстці довідника потребує окремого перегляду.

### Карти героя, Скверна й клятва

«Удар», «Захист» і «Обітниця» використовують файли з `card_faces/`. Карти з префіксом `lab_` доступні в чинному пулі нагород.

| Карта | ID | Доступність у демо | Ігрова ілюстрація |
| --- | --- | --- | --- |
| Скверна | `corruption` | Додається за ефектами, що збільшують Скверну | [corruption.webp](../game/assets/art/catacombs/overgrown/corruption.webp) |
| Темна Рішучість | `dark_resolve` | Нагорода `dark_resolve` | [dark_resolve.webp](../game/assets/art/catacombs/overgrown/dark_resolve.webp) |
| Захист | `defend` | Стартова колода · 4 коп. | [defend.webp](../game/assets/art/catacombs/card_faces/defend.webp) |
| Посилений Захист | `empowered_defend` | Нагорода `empowered_defend` | [empowered_defend.webp](../game/assets/art/catacombs/overgrown/empowered_defend.webp) |
| Посилений Удар | `empowered_strike` | Нагорода `blade` | [empowered_strike.webp](../game/assets/art/catacombs/overgrown/empowered_strike.webp) |
| Заборонений Прийом | `forbidden_technique` | Нагорода `forbidden_technique` | [forbidden_technique.webp](../game/assets/art/catacombs/overgrown/forbidden_technique.webp) |
| Вартовий Крок | `guarded_step` | Стартова колода · 2 коп. | [guarded_step.webp](../game/assets/art/catacombs/overgrown/guarded_step.webp) |
| Таранний удар | `lab_break_stance` | Нагорода `lab_break_stance` | [lab_break_stance.webp](../game/assets/art/catacombs/overgrown/lab_break_stance.webp) |
| Контрудар | `lab_counterstrike` | Нагорода `lab_counterstrike` | [lab_counterstrike.webp](../game/assets/art/catacombs/overgrown/lab_counterstrike.webp) |
| Рішучий Натиск | `lab_decisive_charge` | Нагорода `lab_decisive_charge` | [lab_decisive_charge.webp](../game/assets/art/catacombs/overgrown/lab_decisive_charge.webp) |
| Глибокий Поріз | `lab_deep_cut` | Нагорода `lab_deep_cut` | [lab_deep_cut.webp](../game/assets/art/catacombs/overgrown/lab_deep_cut.webp) |
| Травмуючий Удар | `lab_injuring_strike` | Нагорода `lab_injuring_strike` | [lab_injuring_strike.webp](../game/assets/art/catacombs/overgrown/lab_injuring_strike.webp) |
| Зрив замаху | `lab_interrupting_strike` | Нагорода `lab_interrupting_strike` | [lab_interrupting_strike.webp](../game/assets/art/catacombs/overgrown/lab_interrupting_strike.webp) |
| Пробивний Удар | `lab_piercing_strike` | Нагорода `lab_piercing_strike` | [lab_piercing_strike.webp](../game/assets/art/catacombs/overgrown/lab_piercing_strike.webp) |
| Випад | `lunge` | Стартова колода · 2 коп. | [lunge.webp](../game/assets/art/catacombs/overgrown/lunge.webp) |
| Клятвений Удар | `oath_strike` | Нагорода `oath_strike` | [oath_strike.webp](../game/assets/art/catacombs/overgrown/oath_strike.webp) |
| Стриманий Крок | `restrained_step` | Нагорода `restrained_step` | [restrained_step.webp](../game/assets/art/catacombs/overgrown/restrained_step.webp) |
| Крок Назад | `step_back` | Нагорода `step_back` | [step_back.webp](../game/assets/art/catacombs/overgrown/step_back.webp) |
| Удар | `strike` | Стартова колода · 4 коп. | [strike.webp](../game/assets/art/catacombs/card_faces/strike.webp) |
| Обітниця | `vow` | Стартова колода · 2 коп. | [vow.webp](../game/assets/art/catacombs/card_faces/vow.webp) |
| Клятва Стійкості | `oath_fortitude` | Стартова клятва Носія Клятви · окрема картка HUD | [oath_fortitude.webp](../game/assets/art/catacombs/overgrown/oath_fortitude.webp) |

### Портрети бестіарію

Кістяний Жрець у грі використовує портрет `enemy_seal_warden.webp` з перевизначення HUD. У каталозі його підписуємо іменем чинного боса. [Прив’язка HUD](../game/ui/HUD.tscn) · [Рішення щодо портрета](art/README.md#погоджені-портрети-персонажів)

| Істота | ID | Ігровий портрет |
| --- | --- | --- |
| Кістяний Пес | `enemy_bone_hound` | [enemy_bone_hound.webp](../game/assets/art/catacombs/overgrown/enemy_bone_hound.webp) |
| Кістяний Жрець | `enemy_bone_priest` | [enemy_seal_warden.webp](../game/assets/art/catacombs/overgrown/enemy_seal_warden.webp) |
| Катакомбний Шепіт | `enemy_catacomb_whisper` | [enemy_catacomb_whisper.webp](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.webp) |
| Падший Послушник | `enemy_fallen_acolyte` | [enemy_fallen_acolyte.webp](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.webp) |
| Забутий Раб | `enemy_forgotten_slave` | [enemy_forgotten_slave.webp](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.webp) |
| Гнилий Сторож | `enemy_rotting_guard` | [enemy_rotting_guard.webp](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.webp) |

### Дії ворогів

| Істота | Слот | Карта дії | Ігрова ілюстрація |
| --- | --- | --- | --- |
| Кістяний Пес | A | Подвійний укус | [enemy_bone_hound_double_bite_v2.webp](../game/assets/art/catacombs/overgrown/enemy_bone_hound_double_bite_v2.webp) |
| Кістяний Пес | B | Кидок Пса | [enemy_bone_hound_leap_v2.webp](../game/assets/art/catacombs/overgrown/enemy_bone_hound_leap_v2.webp) |
| Кістяний Пес | C | Наскок | [enemy_bone_hound_pounce_v2.webp](../game/assets/art/catacombs/overgrown/enemy_bone_hound_pounce_v2.webp) |
| Кістяний Пес | D | Відскок | [enemy_bone_hound.intent.d.webp](../game/assets/art/catacombs/overgrown/enemy_bone_hound.intent.d.webp) |
| Кістяний Пес | E | Хижий маневр | [enemy_bone_hound.intent.e.webp](../game/assets/art/catacombs/overgrown/enemy_bone_hound.intent.e.webp) |
| Кістяний Жрець | A | Дотик гниття | [enemy_bone_priest_touch_of_rot.webp](../game/assets/art/catacombs/overgrown/enemy_bone_priest_touch_of_rot.webp) |
| Кістяний Жрець | B | Кістяний оберіг | [enemy_bone_priest_bone_ward.webp](../game/assets/art/catacombs/overgrown/enemy_bone_priest_bone_ward.webp) |
| Кістяний Жрець | C | Гнів Гнилого Бога | [enemy_bone_priest_wrath_of_the_rotting_god.webp](../game/assets/art/catacombs/overgrown/enemy_bone_priest_wrath_of_the_rotting_god.webp) |
| Кістяний Жрець | D | Темний ритуал | [enemy_bone_priest.intent.d.webp](../game/assets/art/catacombs/overgrown/enemy_bone_priest.intent.d.webp) |
| Кістяний Жрець | E | Подвійне прокляття | [enemy_bone_priest.intent.e.webp](../game/assets/art/catacombs/overgrown/enemy_bone_priest.intent.e.webp) |
| Катакомбний Шепіт | A | Заражений шепіт | [enemy_catacomb_whisper_infected_whisper.webp](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_infected_whisper.webp) |
| Катакомбний Шепіт | B | Примарний удар | [enemy_catacomb_whisper_spectral_strike.webp](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_spectral_strike.webp) |
| Катакомбний Шепіт | C | Хвиля гниття | [enemy_catacomb_whisper_rot_wave.webp](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_rot_wave.webp) |
| Катакомбний Шепіт | D | Примарна завіса | [enemy_catacomb_whisper.intent.d.webp](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.intent.d.webp) |
| Катакомбний Шепіт | E | Дотик мороку | [enemy_catacomb_whisper.intent.e.webp](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.intent.e.webp) |
| Падший Послушник | A | Удар Послушника | [enemy_fallen_acolyte_strike.webp](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_strike.webp) |
| Падший Послушник | B | Прикриття обітом | [enemy_fallen_acolyte_vow_guard.webp](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_vow_guard.webp) |
| Падший Послушник | C | Кара | [enemy_fallen_acolyte_punishment.webp](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_punishment.webp) |
| Падший Послушник | D | Непорушний обіт | [enemy_fallen_acolyte.intent.d.webp](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.d.webp) |
| Падший Послушник | E | Проклятий обіт | [enemy_fallen_acolyte.intent.e.webp](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.e.webp) |
| Забутий Раб | A | Ривок кайданами | [enemy_forgotten_slave_shackle_lunge.webp](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_shackle_lunge.webp) |
| Забутий Раб | B | Удар ланцюгом | [enemy_forgotten_slave_chain_strike.webp](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_chain_strike.webp) |
| Забутий Раб | C | Шалений напад | [enemy_forgotten_slave_frenzied_assault.webp](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_frenzied_assault.webp) |
| Забутий Раб | D | Захист кайданами | [enemy_forgotten_slave.intent.d.webp](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.d.webp) |
| Забутий Раб | E | Караючий удар | [enemy_forgotten_slave.intent.e.webp](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.e.webp) |
| Гнилий Сторож | A | Удар Сторожа | [enemy_rotting_guard_strike_slime.webp](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_strike_slime.webp) |
| Гнилий Сторож | B | Прикритий удар | [enemy_rotting_guard_guarded_strike_slime.webp](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_guarded_strike_slime.webp) |
| Гнилий Сторож | C | Важкий замах | [enemy_rotting_guard_heavy_swing_straight.webp](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_heavy_swing_straight.webp) |
| Гнилий Сторож | D | Бойова стійка | [enemy_rotting_guard.intent.d.webp](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.d.webp) |
| Гнилий Сторож | E | Подвійний удар | [enemy_rotting_guard.intent.e.webp](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.e.webp) |

### Події

Події мають власні ілюстрації в панелі зустрічі. «Забутий Щоденник» відображається в окремій області цієї панелі.

| Подія | ID | Ігрова ілюстрація |
| --- | --- | --- |
| Зал Присяг | `oath_hall` | [oath_hall.webp](../game/assets/art/catacombs/overgrown/oath_hall.webp) |
| Кістяний Вівтар | `bone_altar` | [bone_altar.webp](../game/assets/art/catacombs/overgrown/bone_altar.webp) |
| Забутий Щоденник | `forgotten_diary` | [forgotten_diary.webp](../game/assets/art/catacombs/overgrown/forgotten_diary.webp) |
| Зламані Печаті | `broken_seals` | [broken_seals.webp](../game/assets/art/catacombs/overgrown/broken_seals.webp) |
| Мовчазний Храм | `temple` | [temple.webp](../game/assets/art/catacombs/overgrown/temple.webp) |
| Темний Коридор | `corridor` | [corridor.webp](../game/assets/art/catacombs/overgrown/corridor.webp) |
| Тьмяний Струмок | `dim_stream` | [dim_stream.webp](../game/assets/art/catacombs/overgrown/dim_stream.webp) |

### Нагороди

| Нагорода | ID | Позицій у пулі | Зв’язок із каталогом | Ігрова ілюстрація |
| --- | --- | --- | --- | --- |
| Гірке Зілля | `bitter_potion` | 2 | Власна стаття · разовий ефект | [bitter_potion.webp](../game/assets/art/catacombs/overgrown/bitter_potion.webp) |
| Посилений Удар | `blade` | 1 | Карта `empowered_strike` | [empowered_strike.webp](../game/assets/art/catacombs/overgrown/empowered_strike.webp) |
| Темна Рішучість | `dark_resolve` | 1 | Карта `dark_resolve` | [dark_resolve.webp](../game/assets/art/catacombs/overgrown/dark_resolve.webp) |
| Посилений Захист | `empowered_defend` | 1 | Карта `empowered_defend` | [empowered_defend.webp](../game/assets/art/catacombs/overgrown/empowered_defend.webp) |
| Знак Витримки | `endurance_mark` | 2 | Власна стаття · спорядження | [endurance_mark.webp](../game/assets/art/catacombs/overgrown/endurance_mark.webp) |
| Заборонений Ритуал | `forbidden_ritual` | 2 | Власна стаття · разовий ефект | [forbidden_ritual.webp](../game/assets/art/catacombs/overgrown/forbidden_ritual.webp) |
| Заборонений Прийом | `forbidden_technique` | 1 | Карта `forbidden_technique` | [forbidden_technique.webp](../game/assets/art/catacombs/overgrown/forbidden_technique.webp) |
| Порожній Погляд | `hollow_gaze` | 2 | Власна стаття · разовий ефект | [hollow_gaze.webp](../game/assets/art/catacombs/overgrown/hollow_gaze.webp) |
| Таранний удар | `lab_break_stance` | 1 | Карта `lab_break_stance` | [lab_break_stance.webp](../game/assets/art/catacombs/overgrown/lab_break_stance.webp) |
| Контрудар | `lab_counterstrike` | 1 | Карта `lab_counterstrike` | [lab_counterstrike.webp](../game/assets/art/catacombs/overgrown/lab_counterstrike.webp) |
| Рішучий Натиск | `lab_decisive_charge` | 1 | Карта `lab_decisive_charge` | [lab_decisive_charge.webp](../game/assets/art/catacombs/overgrown/lab_decisive_charge.webp) |
| Глибокий Поріз | `lab_deep_cut` | 1 | Карта `lab_deep_cut` | [lab_deep_cut.webp](../game/assets/art/catacombs/overgrown/lab_deep_cut.webp) |
| Травмуючий Удар | `lab_injuring_strike` | 1 | Карта `lab_injuring_strike` | [lab_injuring_strike.webp](../game/assets/art/catacombs/overgrown/lab_injuring_strike.webp) |
| Зрив замаху | `lab_interrupting_strike` | 1 | Карта `lab_interrupting_strike` | [lab_interrupting_strike.webp](../game/assets/art/catacombs/overgrown/lab_interrupting_strike.webp) |
| Пробивний Удар | `lab_piercing_strike` | 1 | Карта `lab_piercing_strike` | [lab_piercing_strike.webp](../game/assets/art/catacombs/overgrown/lab_piercing_strike.webp) |
| Клятвений Удар | `oath_strike` | 1 | Карта `oath_strike` | [oath_strike.webp](../game/assets/art/catacombs/overgrown/oath_strike.webp) |
| Сувій Очищення | `purification_scroll` | 2 | Власна стаття · разовий ефект | [purification_scroll.webp](../game/assets/art/catacombs/overgrown/purification_scroll.webp) |
| Очищений Обіт | `purified_vow` | 2 | Власна стаття · разовий ефект | [purified_vow.webp](../game/assets/art/catacombs/overgrown/purified_vow.webp) |
| Зілля Крові | `rest` | 2 | Власна стаття · разовий ефект | [rest.webp](../game/assets/art/catacombs/overgrown/rest.webp) |
| Стриманий Крок | `restrained_step` | 1 | Карта `restrained_step` | [restrained_step.webp](../game/assets/art/catacombs/overgrown/restrained_step.webp) |
| Крок Назад | `step_back` | 1 | Карта `step_back` | [step_back.webp](../game/assets/art/catacombs/overgrown/step_back.webp) |

### Сорочки

У довіднику їх можна показати один раз як оформлення колод. Сліпі нагороди використовують сорочку героя.

| Оформлення | Ігрова ілюстрація |
| --- | --- |
| Колода героя, скид і закрита нагорода | [card_back_player.png](../game/assets/art/catacombs/card_backs/ui/card_back_player.png) |
| Колода підземелля | [card_back_dungeon.png](../game/assets/art/catacombs/card_backs/ui/card_back_dungeon.png) |

### Пріоритети ілюстрацій для верстки

- **Відсутні ілюстрації.** Для перевіреного набору генерація не потрібна.
- **Катакомбний Шепіт.** На портреті й карті «Примарна завіса» схожий центральний мотив — обличчя в оливковій млі під аркою. Файли різні. Під час верстки залишити повний кадр «Завіси» з потоком мли донизу та звірити, чи вона відрізняється від портрета в мініатюрі. Це перевірка читабельності, а не завдання на заміну арту.
- **Зілля та клятви.** Гірке Зілля має низький флакон із жовтуватою рідиною, Зілля Крові — округлий флакон із винно-червоною рідиною. «Обітниця» показує медальйон, «Клятва Стійкості» — руку на плиті зі знаком. Зберегти ці відмінності при кадруванні. [Погоджене Зілля Крові](art/audits/v1.0/reviews/rest.md)
- **Погодження.** Чинний файл і явне рішення власника звіряємо за художніми записами та звітом інтеграції. Ця інвентаризація перевіряє придатність джерел для підготовки каталогу. Остаточна перевірка кадрування у верстці й погодження публікації залишаються етапами видання. [Художня документація](art/README.md) · [Художній аудит](art/audits/v1.0/ART_AUDIT_REPORT.md)
