# Забуті Катакомби — ілюстрований бестіарій і каталог карт

Довідник демоверсії Cursed Dungeon станом на 19 грудня 2026 року. Тут є всі 85 записів про істот, карти героя, клятву, ворожі дії, події й нагороди, а також обидві сорочки. Кожна ілюстрація відкривається за кліком. Відомості про походження подані в межах доступного канону, а невідомі деталі позначені в самих статтях.

Давні боги й смертні заточили Нервата, Гнилого Бога, у його храмі під горами. Коли печаті ослабли, Скверна почала отруювати Астенор. Король покликав добровольців до підземель. Перед походом вони склали священні клятви, а вцілілі Носії Клятви спускаються в Забуті Катакомби. [Пролог](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md) · [Канон світу](https://app.notion.com/p/42a0a9f1388881e8baa0d2dda7337747)

**Спойлери.** Стаття про фінального боса, його дії та наслідки подій розкривають ігрові й сюжетні подробиці.

## <a id="contents"></a>Зміст

- [Бестіарій](#bestiary) · 6 істот
- [Карти героя й Скверна](#hero-cards) · 20 карт
- [Клятва](#oaths) · 1 карта
- [Ворожі дії](#enemy-intents) · 30 карт
- [Події](#events) · 7 записів
- [Нагороди](#rewards) · 21 карта
- [Сорочки](#card-backs) · 2 ілюстрації
- [Джерела правил і лору](#sources)

**Як читати ефекти.** HP — здоров’я, ЕН — енергія. Шкода й блок наведені до ситуативних модифікаторів. Ефекти з умовою втрати HP перевіряють шкоду, що пройшла через блок. Спільний ліміт бонусного добору — дві карти на хід. Звичайний запуск демо використовує Hardcore. Easy та Normal доступні внутрішнім тестам. [Правила підземелля](../game/data/dungeons/dungeon_demo_v13_1.json) · [Профілі складності](../game/data/difficulty/demo_profiles.json) · [Запуск демо](../game/bootstrap/GameShell.gd)

## <a id="bestiary"></a>Бестіарій

[Гнилий Сторож](#enemy-enemy_rotting_guard) · [Кістяний Пес](#enemy-enemy_bone_hound) · [Забутий Раб](#enemy-enemy_forgotten_slave) · [Катакомбний Шепіт](#enemy-enemy_catacomb_whisper) · [Падший Послушник](#enemy-enemy_fallen_acolyte) · [Кістяний Жрець](#enemy-enemy_bone_priest)

### <a id="enemy-enemy_rotting_guard"></a>Гнилий Сторож

[![Обличчя Гнилого Сторожа під темним шоломом](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.webp)](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.webp)

**Опис.** Під шоломом проступає майже кістяне обличчя. Сторож зберігає військову стійку й володіє двома мечами. У «Важкому замаху» він використовує дворучний, в інших намірах — одноручний. Для захисту має круглий щит.

**Відома історія.** У погодженому кадрі прологу Гнилий Сторож лежить біля полеглих Носіїв Клятви після засідки на експедицію. Кого він охороняв раніше та ким був за життя, ще не встановлено. [Кадр 11 прологу](art/prologue/README.md#кадри) · [Профіль Сторожа](https://app.notion.com/p/4370a9f1388881e3813fcdf12b380917)

**Ігровий ефект.** Звичайний ворог із 28 HP. Чергує одиночні й подвійні удари із захистом. «Бойова стійка» готує +4 шкоди до першого удару наступної атакувальної дії.

**Дії.** [A · Удар Сторожа](#intent-enemy_rotting_guard.intent.a) · [B · Прикритий удар](#intent-enemy_rotting_guard.intent.b) · [C · Важкий замах](#intent-enemy_rotting_guard.intent.c) · [D · Бойова стійка](#intent-enemy_rotting_guard.intent.d) · [E · Подвійний удар](#intent-enemy_rotting_guard.intent.e)

### <a id="enemy-enemy_bone_hound"></a>Кістяний Пес

[![Кістяний звір із важким нашийником і ланцюгом](../game/assets/art/catacombs/overgrown/enemy_bone_hound.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_hound.webp)

**Опис.** Чотириногий звір з оголеними ребрами, зеленавим світлом в очницях і важким нашийником. Між наскоками відступає на кілька кроків.

**Відома історія.** Походження Пса й історія нашийника ще невідомі. У канонічному профілі Мисливиці череп кістяного пса висить на її поясі. [Профіль Пса](https://app.notion.com/p/4370a9f1388881bdadd9fb493af5abac) · [Профіль Мисливиці](https://app.notion.com/p/4370a9f13888814caee3c2ec054a54e0)

**Ігровий ефект.** Звичайний ворог із 22 HP. Має подвійну атаку, підготовку й Наскок, який спричиняє Виснаження за втрати HP героєм.

**Дії.** [A · Подвійний укус](#intent-enemy_bone_hound.intent.a) · [B · Кидок Пса](#intent-enemy_bone_hound.intent.b) · [C · Наскок](#intent-enemy_bone_hound.intent.c) · [D · Відскок](#intent-enemy_bone_hound.intent.d) · [E · Хижий маневр](#intent-enemy_bone_hound.intent.e)

### <a id="enemy-enemy_forgotten_slave"></a>Забутий Раб

[![Виснажений бранець з обірваними кайданами](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.webp)](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.webp)

**Опис.** Виснажений бранець у подертому одязі. Ланки на його зап’ястях слугують і зброєю, і захистом.

**Відома історія.** У підтвердженій концепції його підкорила темна сила Гнилого Бога. Хто закував його в кайдани, коли це сталося і чи зберіг він власну свідомість, ще невідомо. [Профіль Раба](https://app.notion.com/p/42a0a9f138888135b9e4d26334ef9ef1)

**Ігровий ефект.** Звичайний ворог із 24 HP. Перед другим ударом «Шаленого нападу» зменшує залишок блоку героя вдвічі. Втеча додає 1 карту Скверни понад ціну складності, тобто 4 загалом у Hardcore.

**Дії.** [A · Ривок кайданами](#intent-enemy_forgotten_slave.intent.a) · [B · Удар ланцюгом](#intent-enemy_forgotten_slave.intent.b) · [C · Шалений напад](#intent-enemy_forgotten_slave.intent.c) · [D · Захист кайданами](#intent-enemy_forgotten_slave.intent.d) · [E · Караючий удар](#intent-enemy_forgotten_slave.intent.e)

### <a id="enemy-enemy_catacomb_whisper"></a>Катакомбний Шепіт

[![Обличчя в зеленуватій млі під кам’яною аркою](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.webp)](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.webp)

**Опис.** Згусток диму з людськими обличчями, які проступають і знову розчиняються під кам’яною аркою.

**Відома історія.** Чиї це обличчя, що Шепіт говорить і як він виник, поки не встановлено. [Профіль Шепоту](https://app.notion.com/p/42a0a9f1388881069a46de0a93439d43)

**Ігровий ефект.** Звичайний ворог із 25 HP. Його дії додають Скверну або накладають Гниття плоті. Першу карту Скверни, яку мав би додати саме намір Шепоту в цьому бою, гра пропускає.

**Дії.** [A · Заражений шепіт](#intent-enemy_catacomb_whisper.intent.a) · [B · Примарний удар](#intent-enemy_catacomb_whisper.intent.b) · [C · Хвиля гниття](#intent-enemy_catacomb_whisper.intent.c) · [D · Примарна завіса](#intent-enemy_catacomb_whisper.intent.d) · [E · Дотик мороку](#intent-enemy_catacomb_whisper.intent.e)

### <a id="enemy-enemy_fallen_acolyte"></a>Падший Послушник

[![Послушник у рясі тримає в долоні зеленавий туман](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.webp)](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.webp)

**Опис.** Служитель у потертій рясі з каптуром, що прикривається обітом і спрямовує зеленаву млу з долонь.

**Відома історія.** Кому він служив раніше і чи свідомо піддався Скверні, ще не встановлено. [Профіль Послушника](https://app.notion.com/p/42a0a9f1388881b8b072fc09adbad516)

**Ігровий ефект.** Звичайний ворог із 30 HP. Наміри A, B та C посилюються після ходу, у якому герой не атакував. Намір E накладає Тління м’язів.

**Дії.** [A · Удар Послушника](#intent-enemy_fallen_acolyte.intent.a) · [B · Прикриття обітом](#intent-enemy_fallen_acolyte.intent.b) · [C · Кара](#intent-enemy_fallen_acolyte.intent.c) · [D · Непорушний обіт](#intent-enemy_fallen_acolyte.intent.d) · [E · Проклятий обіт](#intent-enemy_fallen_acolyte.intent.e)

### <a id="enemy-enemy_bone_priest"></a>Кістяний Жрець

[![Обличчя Кістяного Жерця під темним каптуром](../game/assets/art/catacombs/overgrown/enemy_seal_warden.webp)](../game/assets/art/catacombs/overgrown/enemy_seal_warden.webp)

**Фінальний бос · спойлер.**

**Опис.** Служитель Гнилого Бога в темному каптурі, з кістяним обличчям і знаком на застібці плаща.

**Відома історія.** **Спойлер.** Після давньої війни Жерця поховали під горами. Ослаблення печатей пробудило його, і він повернувся до ритуалу, який поширює Скверну та наближає звільнення його володаря. Ім’я Жерця і життя до війни невідомі. [Профіль Жерця](https://app.notion.com/p/4370a9f1388881929878c3be65a49c3d) · [Опис у грі](../game/localization/uk.po)

**Ігровий ефект.** **Спойлер.** Бос восьмої кімнати, 30 HP, втеча недоступна. Перший смертельний удар або тик руйнує печать. Жрець переходить у фазу II з 11 HP й невразливістю до кінця обміну, а герой отримує 1 карту Скверни. Якщо герой вижив, на початку першого повного ходу фази II він одноразово отримує +1 ЕН. Наміри C та E посилюються за фазою на момент оголошення.

**Дії.** [A · Дотик гниття](#intent-enemy_bone_priest.intent.a) · [B · Кістяний оберіг](#intent-enemy_bone_priest.intent.b) · [C · Гнів Гнилого Бога](#intent-enemy_bone_priest.intent.c) · [D · Темний ритуал](#intent-enemy_bone_priest.intent.d) · [E · Подвійне прокляття](#intent-enemy_bone_priest.intent.e)

[До змісту](#contents)

## <a id="hero-cards"></a>Карти героя й Скверна

Вартовий починає з 14 карт п’яти видів. Бойову колоду можна розширити активними нагородами. Карти Скверни надходять від дій, подій і нагород, що додають зараження. [Стартова колода](../game/data/archetypes/player_archetypes.json) · [Дані карт](../game/data/content/cards.json)

**Стартова колода.** [Удар](#card-strike) · [Захист](#card-defend) · [Обітниця](#card-vow) · [Вартовий Крок](#card-guarded_step) · [Випад](#card-lunge)

**Карти з нагород.** [Посилений Удар](#card-empowered_strike) · [Посилений Захист](#card-empowered_defend) · [Клятвений Удар](#card-oath_strike) · [Стриманий Крок](#card-restrained_step) · [Крок Назад](#card-step_back) · [Темна Рішучість](#card-dark_resolve) · [Заборонений Прийом](#card-forbidden_technique) · [Таранний удар](#card-lab_break_stance) · [Контрудар](#card-lab_counterstrike) · [Рішучий Натиск](#card-lab_decisive_charge) · [Глибокий Поріз](#card-lab_deep_cut) · [Травмуючий Удар](#card-lab_injuring_strike) · [Зрив замаху](#card-lab_interrupting_strike) · [Пробивний Удар](#card-lab_piercing_strike)

**Зараження.** [Скверна](#card-corruption)

### <a id="card-strike"></a>Удар

[![Клинок у сталевій рукавиці](../game/assets/art/catacombs/card_faces/strike.webp)](../game/assets/art/catacombs/card_faces/strike.webp)

**Атака · 1 ЕН.** Стартова колода, 4 копії.

**Опис.** Прямий удар мечем, з якого починається бойовий набір Вартового.

**Відома історія.** Меч — частина спорядження Вартового, колишнього захисника королівства. Окремої історії цього прийому в лорі ще немає. [Профіль Вартового](https://app.notion.com/p/4370a9f13888814caee3c2ec054a54e0)

**Ігровий ефект.** Завдає 6 шкоди.

### <a id="card-defend"></a>Захист

[![Круглий щит із металевим умбоном](../game/assets/art/catacombs/card_faces/defend.webp)](../game/assets/art/catacombs/card_faces/defend.webp)

**Навичка · 1 ЕН.** Стартова колода, 4 копії.

**Опис.** Вартовий приймає удар на круглий щит.

**Відома історія.** Круглий щит належить до канонічного спорядження Вартового. Історія саме цього щита ще не встановлена. [Профіль Вартового](https://app.notion.com/p/4370a9f13888814caee3c2ec054a54e0)

**Ігровий ефект.** Дає 5 блоку.

### <a id="card-vow"></a>Обітниця

[![Медальйон із Залізним вузлом Ардека на бордовому плащі поруч із клинком](../game/assets/art/catacombs/card_faces/vow.webp)](../game/assets/art/catacombs/card_faces/vow.webp)

**Навичка · 1 ЕН.** Стартова колода, 2 копії.

**Опис.** На бордовому плащі Вартового лежить медальйон із Залізним вузлом Ардека. Поруч блищить лезо меча.

**Відома історія.** Перед походом добровольці склали священні клятви й стали Носіями Клятви. На підвісці вирізняється Залізний вузол, знак Ардека. Історія конкретної підвіски невідома. [Пролог, сцена 10](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md#сцена-10-священна-клятва) · [Знак на підвісці](art/audits/v1.0/reviews/vow.md)

**Ігровий ефект.** Дає 3 блоку. Наступна атака після цієї карти в тому самому ході отримує +3 шкоди. Бонуси кількох Обітниць додаються. Невикористані зникають наприкінці ходу.

### <a id="card-guarded_step"></a>Вартовий Крок

[![Латні чоботи обережно ступають по кам’яній підлозі](../game/assets/art/catacombs/overgrown/guarded_step.webp)](../game/assets/art/catacombs/overgrown/guarded_step.webp)

**Навичка · 1 ЕН.** Стартова колода, 2 копії.

**Опис.** Обережний крок у захисній стійці, що дозволяє зберегти сили для наступного обміну.

**Відома історія.** Прийом належить до стартового набору Вартового. Хто його розробив і як його навчали, у лорі ще не встановлено.

**Ігровий ефект.** Дає 6 блоку. Якщо за весь хід герой не зіграв жодної атаки, він отримує +1 ЕН на початку наступного ходу. Кілька копій дають цей бонус лише один раз.

### <a id="card-lunge"></a>Випад

[![Вістря меча спрямоване вперед із темряви](../game/assets/art/catacombs/overgrown/lunge.webp)](../game/assets/art/catacombs/overgrown/lunge.webp)

**Атака · 1 ЕН.** Стартова колода, 2 копії.

**Опис.** Спрямований уперед випад мечем. Основний акцент ілюстрації — вістря й витягнута рука.

**Відома історія.** Це один зі стартових прийомів Вартового. Походження прийому ще не описане.

**Ігровий ефект.** Завдає 5 шкоди або 8, якщо безпосередньо перед ударом ворог має хоча б 1 блок. Блок ворога поглинає шкоду в обох випадках.

### <a id="card-empowered_strike"></a>Посилений Удар

[![Меч із червонуватим відблиском уздовж леза](../game/assets/art/catacombs/overgrown/empowered_strike.webp)](../game/assets/art/catacombs/overgrown/empowered_strike.webp)

**Атака · 1 ЕН.** Нагорода «[Посилений Удар](#reward-blade)».

**Опис.** Посилений удар мечем, який на ілюстрації вирізняється червонуватим відблиском на сталі.

**Відома історія.** Джерело посилення та історія зображеного клинка ще не встановлені.

**Ігровий ефект.** Завдає 9 шкоди.

### <a id="card-empowered_defend"></a>Посилений Захист

[![Видовжений щит із металевим оздобленням](../game/assets/art/catacombs/overgrown/empowered_defend.webp)](../game/assets/art/catacombs/overgrown/empowered_defend.webp)

**Навичка · 1 ЕН.** Нагорода «[Посилений Захист](#reward-empowered_defend)».

**Опис.** Посилений захист представлено видовженим щитом із металевим окуттям.

**Відома історія.** Власник щита й походження його оздоблення ще не встановлені.

**Ігровий ефект.** Дає 8 блоку.

### <a id="card-oath_strike"></a>Клятвений Удар

[![Лицар здіймає меч над плечем](../game/assets/art/catacombs/overgrown/oath_strike.webp)](../game/assets/art/catacombs/overgrown/oath_strike.webp)

**Атака · 1 ЕН.** Нагорода «[Клятвений Удар](#reward-oath_strike)».

**Опис.** Удар із широкого замаху, який розкриває силу активної клятви, поки герой тримає захист.

**Відома історія.** Пролог розповідає, що клятви дали добровольцям частину божественної сили. Походження саме цього прийому невідоме. [Пролог, сцена 10](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md#сцена-10-священна-клятва) · [Ілюстрація замаху](art/audits/v1.0/reviews/oath_strike.md)

**Ігровий ефект.** Завдає 6 шкоди. За активної Клятви Стійкості й наявності в героя хоча б 1 блоку безпосередньо перед ударом завдає 11.

### <a id="card-restrained_step"></a>Стриманий Крок

[![Боєць зі щитом стримано ступає вперед](../game/assets/art/catacombs/overgrown/restrained_step.webp)](../game/assets/art/catacombs/overgrown/restrained_step.webp)

**Навичка · 1 ЕН.** Нагорода «[Стриманий Крок](#reward-restrained_step)».

**Опис.** Боєць робить крок під прикриттям щита й зберігає можливість відповісти одним ударом.

**Відома історія.** Школу або вчителя цього прийому в лорі ще не визначено.

**Ігровий ефект.** Дає 5 блоку. Якщо за весь хід зіграно рівно одну карту атаки, додає 1 карту до добору на початку наступного ходу. Враховується спільний ліміт у 2 додаткові карти.

### <a id="card-step_back"></a>Крок Назад

[![Латні чоботи зміщуються назад по каменю](../game/assets/art/catacombs/overgrown/step_back.webp)](../game/assets/art/catacombs/overgrown/step_back.webp)

**Навичка · 1 ЕН.** Нагорода «[Крок Назад](#reward-step_back)».

**Опис.** Крок назад розриває дистанцію й дає час підготувати наступну дію.

**Відома історія.** Окремої історії прийому ще немає.

**Ігровий ефект.** Дає 3 блоку й додає 2 карти до добору на початку наступного ходу. Враховується спільний ліміт у 2 додаткові карти.

### <a id="card-dark_resolve"></a>Темна Рішучість

[![Стиснутий кулак на тлі червоного плаща](../game/assets/art/catacombs/overgrown/dark_resolve.webp)](../game/assets/art/catacombs/overgrown/dark_resolve.webp)

**Навичка · 0 ЕН.** Нагорода «[Темна Рішучість](#reward-dark_resolve)».

**Опис.** Мить рішучості, коли герой погоджується прийняти Скверну заради переваги в наступному ході.

**Відома історія.** Служителі Нервата в каноні використовують Скверну, щоб посилювати себе. Окремої історії Темної Рішучості та її походження ще немає. [Лор Скверни](https://app.notion.com/p/42a0a9f138888121bbb9c01d30f76f58)

**Ігровий ефект.** Одразу додає 1 карту Скверни. На початку наступного ходу дає 2 додаткові карти в межах спільного ліміту добору.

### <a id="card-forbidden_technique"></a>Заборонений Прийом

[![Лицар із мечем, за яким тягнеться зеленавий серпанок](../game/assets/art/catacombs/overgrown/forbidden_technique.webp)](../game/assets/art/catacombs/overgrown/forbidden_technique.webp)

**Атака · 2 ЕН.** Нагорода «[Заборонений Прийом](#reward-forbidden_technique)».

**Опис.** Потужний удар, ціною якого стає зараження колоди героя.

**Відома історія.** Використання сили Скверни відоме з лору, але походження прийому й причина заборони ще не встановлені. [Лор Скверни](https://app.notion.com/p/42a0a9f138888121bbb9c01d30f76f58)

**Ігровий ефект.** Завдає 20 шкоди та додає 1 карту Скверни.

### <a id="card-lab_break_stance"></a>Таранний удар

[![Лицар вривається вперед, виставивши круглий щит](../game/assets/art/catacombs/overgrown/lab_break_stance.webp)](../game/assets/art/catacombs/overgrown/lab_break_stance.webp)

**Атака · 1 ЕН.** Нагорода «[Таранний удар](#reward-lab_break_stance)».

**Опис.** Натиск, який збиває стійку супротивника й заважає йому знову прикритися.

**Відома історія.** Авторство або військова традиція цього прийому ще не визначені.

**Ігровий ефект.** Завдає 4 шкоди й накладає Порушення стійки навіть за повного блоку. Ворог отримує на 50% менше нового блоку в поточному й наступному обмінах. Наявний блок від стану не зникає.

### <a id="card-lab_counterstrike"></a>Контрудар

[![Лицар тримає меч напоготові за круглим щитом](../game/assets/art/catacombs/overgrown/lab_counterstrike.webp)](../game/assets/art/catacombs/overgrown/lab_counterstrike.webp)

**Атака · 1 ЕН.** Нагорода «[Контрудар](#reward-lab_counterstrike)».

**Опис.** Поєднання відповіді мечем і захисту щитом. Найсильніше діє проти оголошеної атаки.

**Відома історія.** Контратаки належать до бойового стилю Вартового. Окремої історії цього прийому ще немає. [Профіль Вартового](https://app.notion.com/p/4370a9f13888814caee3c2ec054a54e0)

**Ігровий ефект.** Завдає 3 шкоди, потім дає 3 блоку. Якщо оголошений намір ворога містить атаку, базова шкода стає 6.

### <a id="card-lab_decisive_charge"></a>Рішучий Натиск

[![Лицар наступає, тримаючи меч і щит](../game/assets/art/catacombs/overgrown/lab_decisive_charge.webp)](../game/assets/art/catacombs/overgrown/lab_decisive_charge.webp)

**Атака · 2 ЕН.** Нагорода «[Рішучий Натиск](#reward-lab_decisive_charge)».

**Опис.** Рішучий наступ із мечем, після якого герой встигає прикритися щитом.

**Відома історія.** Хто першим застосував цей прийом, у лорі ще не зазначено.

**Ігровий ефект.** Завдає 13 шкоди, потім дає 2 блоку.

### <a id="card-lab_deep_cut"></a>Глибокий Поріз

[![Лезо проходить біля розсіченої тканини й ушкодженого обладунку](../game/assets/art/catacombs/overgrown/lab_deep_cut.webp)](../game/assets/art/catacombs/overgrown/lab_deep_cut.webp)

**Атака · 1 ЕН.** Нагорода «[Глибокий Поріз](#reward-lab_deep_cut)».

**Опис.** Поріз, небезпечний тривалою втратою здоров’я після самого удару.

**Відома історія.** Походження прийому й окрема пов’язана з ним історія поки невідомі.

**Ігровий ефект.** Завдає 4 шкоди. Якщо сам удар зняв HP, накладає Розсічення. Ворог втрачає по 3 HP наприкінці двох наступних обмінів, якщо бій триває. Тики ігнорують блок.

### <a id="card-lab_injuring_strike"></a>Травмуючий Удар

[![Два клинки сходяться біля передпліччя у латах](../game/assets/art/catacombs/overgrown/lab_injuring_strike.webp)](../game/assets/art/catacombs/overgrown/lab_injuring_strike.webp)

**Атака · 1 ЕН.** Нагорода «[Травмуючий Удар](#reward-lab_injuring_strike)».

**Опис.** Удар, який після поранення послаблює наступні дії супротивника.

**Відома історія.** Історія прийому й особа його творця ще не визначені.

**Ігровий ефект.** Завдає 4 шкоди. Якщо сам удар зняв HP, накладає Травмування. Ворог завдає на 20% менше шкоди в поточному й наступному обмінах.

### <a id="card-lab_interrupting_strike"></a>Зрив замаху

[![Клинок перехоплює руку супротивника з піднятою зброєю](../game/assets/art/catacombs/overgrown/lab_interrupting_strike.webp)](../game/assets/art/catacombs/overgrown/lab_interrupting_strike.webp)

**Атака · 1 ЕН.** Нагорода «[Зрив замаху](#reward-lab_interrupting_strike)».

**Опис.** Випереджальна атака, що зриває вже підготовлене посилення ворога.

**Відома історія.** Походження прийому ще не описане.

**Ігровий ефект.** Завдає 5 шкоди й скасовує наявну підготовку ворога навіть за повного блоку. Базова дія ворога лишається. Якщо ворог саме оголосив нову підготовку, він зможе створити її своєю відповіддю.

### <a id="card-lab_piercing_strike"></a>Пробивний Удар

[![Лицар із щитом спрямовує меч уперед](../game/assets/art/catacombs/overgrown/lab_piercing_strike.webp)](../game/assets/art/catacombs/overgrown/lab_piercing_strike.webp)

**Атака · 1 ЕН.** Нагорода «[Пробивний Удар](#reward-lab_piercing_strike)».

**Опис.** Спроба пробити оборону одним ударом і відкрити ворога для наступних атак.

**Відома історія.** Походження прийому й історія зображеної зброї ще не встановлені.

**Ігровий ефект.** Завдає 4 шкоди. Якщо сам удар зняв HP, накладає Пробиту оборону. Подальші атаки героя завдають на 25% більше шкоди до блоку в поточному та наступному обмінах.

### <a id="card-corruption"></a>Скверна

[![Знак Нервата проступає в зеленуватому тумані](../game/assets/art/catacombs/overgrown/corruption.webp)](../game/assets/art/catacombs/overgrown/corruption.webp)

**Скверна · не розігрується · додається через ефекти зараження.**

**Опис.** Загроза, яка накопичується в колоді й займає місце, потрібне для бойових карт.

**Відома історія.** Скверна — сила Гнилого Бога Нервата. Після ослаблення печатей вона поширюється через слиз і випари. На карті туман утворює «Поширення волі», спотворений знак Нервата. [Лор Скверни](https://app.notion.com/p/42a0a9f138888121bbb9c01d30f76f58) · [Знаки Нервата](../game/assets/art/sacred_symbols/nervat/README.md)

**Ігровий ефект.** Займає слот у руці, не готується до розіграшу й іде в скид наприкінці ходу. У стартовій заміні кожна вибрана карта Скверни коштує HP навіть у межах безплатних замін інших карт. У звичайному запуску демо ціна становить 3 HP за карту. Заміна відправляє Скверну в скид колоди, з якої вона може повернутися в руку.

[До змісту](#contents)

## <a id="oaths"></a>Клятва

### <a id="oath-oath_fortitude"></a>Клятва Стійкості

[![Рукавиця на плиті з вирізьбленим Залізним вузлом](../game/assets/art/catacombs/overgrown/oath_fortitude.webp)](../game/assets/art/catacombs/overgrown/oath_fortitude.webp)

**Опис.** Стартова клятва Носія Клятви, яку гра показує окремою карткою в HUD.

**Відома історія.** Перед походом добровольці одержали частину божественної сили після священних клятв. Знак на плиті належить Ардеку. Текст і походження окремої Клятви Стійкості ще невідомі. [Пролог, сцена 10](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md#сцена-10-священна-клятва) · [Ілюстрація клятви](art/audits/v1.0/reviews/oath_fortitude.md)

**Ігровий ефект.** Якщо наприкінці обміну герой має невитрачену енергію й бій триває, переносить до 3 залишкового блоку в наступний обмін. За нульової енергії залишок блоку зникає. Активна клятва дає змогу посилити [Клятвений Удар](#card-oath_strike) за наявності блоку.

[До змісту](#contents)

## <a id="enemy-intents"></a>Ворожі дії

Усі шість ворогів мають по п’ять намірів A–E. Чиста оборона не витрачає підготовку. Новий захисний намір, який готує бонус, замінює наявний бонус цього ворога. Підготовку витрачає наступна атакувальна дія або скасовує [Зрив замаху](#card-lab_interrupting_strike). [Дані ворогів](../game/data/content/enemies.json) · [Правила намірів](../game/battle/EnemyIntent.gd) · [Підготовка](../game/battle/EnemyPreparation.gd)

[Гнилий Сторож](#actions-enemy_rotting_guard) · [Кістяний Пес](#actions-enemy_bone_hound) · [Забутий Раб](#actions-enemy_forgotten_slave) · [Катакомбний Шепіт](#actions-enemy_catacomb_whisper) · [Падший Послушник](#actions-enemy_fallen_acolyte) · [Кістяний Жрець](#actions-enemy_bone_priest)

### <a id="actions-enemy_rotting_guard"></a>Гнилий Сторож

[До статті бестіарію](#enemy-enemy_rotting_guard)

#### <a id="intent-enemy_rotting_guard.intent.a"></a>A. Удар Сторожа

[![Виставлений уперед меч Сторожа](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_strike_slime.webp)](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_strike_slime.webp)

**Опис.** Сторож простягає клинок і завдає короткого прямого удару.

**Відома історія.** Окремої історії прийому ще немає.

**Ігровий ефект.** Завдає 7 шкоди.

#### <a id="intent-enemy_rotting_guard.intent.b"></a>B. Прикритий удар

[![Меч Сторожа виходить з-за круглого щита](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_guarded_strike_slime.webp)](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_guarded_strike_slime.webp)

**Опис.** Сторож атакує, зберігаючи щит між собою та героєм.

**Відома історія.** Походження щита і прийому ще не встановлене.

**Ігровий ефект.** Завдає 5 шкоди. Отримує 2 блоку.

#### <a id="intent-enemy_rotting_guard.intent.c"></a>C. Важкий замах

[![Сторож підводить меч для важкого замаху](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_heavy_swing_straight.webp)](../game/assets/art/catacombs/overgrown/enemy_rotting_guard_heavy_swing_straight.webp)

**Опис.** Сторож підводить дворучний меч для одного сильного удару.

**Відома історія.** Де Сторож навчився цього прийому, поки невідомо.

**Ігровий ефект.** Завдає 12 шкоди.

#### <a id="intent-enemy_rotting_guard.intent.d"></a>D. Бойова стійка

[![Сторож стоїть із піднятим щитом і мечем напоготові](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.d.webp)](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.d.webp)

**Опис.** Сторож приймає бойову стійку й готує сильнішу відповідь.

**Відома історія.** Попередня служба Сторожа й походження цієї стійки ще невідомі.

**Ігровий ефект.** Дає ворогові 6 блоку. Готує +4 шкоди до першого удару наступної атакувальної дії.

#### <a id="intent-enemy_rotting_guard.intent.e"></a>E. Подвійний удар

[![Сторож проводить мечем дугу біля підлоги](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.e.webp)](../game/assets/art/catacombs/overgrown/enemy_rotting_guard.intent.e.webp)

**Опис.** Послідовність із двох коротких ударів мечем.

**Відома історія.** Історію цієї комбінації ще не описано.

**Ігровий ефект.** Завдає 2 × 4 шкоди.

### <a id="actions-enemy_bone_hound"></a>Кістяний Пес

[До статті бестіарію](#enemy-enemy_bone_hound)

#### <a id="intent-enemy_bone_hound.intent.a"></a>A. Подвійний укус

[![Крупний план розкритої пащі Кістяного Пса](../game/assets/art/catacombs/overgrown/enemy_bone_hound_double_bite_v2.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_hound_double_bite_v2.webp)

**Опис.** Пес двічі поспіль намагається схопити героя зубами.

**Відома історія.** Походження Пса ще невідоме. Укус належить до його спостережуваної поведінки.

**Ігровий ефект.** Завдає 2 × 7 шкоди.

#### <a id="intent-enemy_bone_hound.intent.b"></a>B. Кидок Пса

[![Пес вистрибує над кам’яною підлогою](../game/assets/art/catacombs/overgrown/enemy_bone_hound_leap_v2.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_hound_leap_v2.webp)

**Опис.** Пес долає відстань одним довгим стрибком і атакує з розгону.

**Відома історія.** Окремої лорної історії кидка ще немає.

**Ігровий ефект.** Завдає 10 шкоди.

#### <a id="intent-enemy_bone_hound.intent.c"></a>C. Наскок

[![Кістяний Пес стрибає просто на героя](../game/assets/art/catacombs/overgrown/enemy_bone_hound_pounce_v2.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_hound_pounce_v2.webp)

**Опис.** Пес кидається фронтально, змушуючи героя витратити сили на захист.

**Відома історія.** Походження цього різновиду атаки в лорі ще не описано.

**Ігровий ефект.** Завдає 10 шкоди. Додатковий стан діє, якщо герой втратив HP від удару й вижив. Виснаження віднімає 1 ЕН на початку наступного ходу героя.

#### <a id="intent-enemy_bone_hound.intent.d"></a>D. Відскок

[![Пес відступає на сходинку, ланцюг звисає до підлоги](../game/assets/art/catacombs/overgrown/enemy_bone_hound.intent.d.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_hound.intent.d.webp)

**Опис.** Звір віддаляється, збираючись кинутися вперед, коли відкриється нагода.

**Відома історія.** Провислий ланцюг видно на ілюстрації. Його попереднє призначення невідоме.

**Ігровий ефект.** Дає ворогові 5 блоку. Готує +3 шкоди до першого удару наступної атакувальної дії.

#### <a id="intent-enemy_bone_hound.intent.e"></a>E. Хижий маневр

[![Пес пригинається й обходить кам’яну сходинку](../game/assets/art/catacombs/overgrown/enemy_bone_hound.intent.e.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_hound.intent.e.webp)

**Опис.** Пес змінює напрям руху й атакує з низької позиції.

**Відома історія.** Окремої історії хижого маневру ще немає.

**Ігровий ефект.** Завдає 7 шкоди. Отримує 2 блоку.

### <a id="actions-enemy_forgotten_slave"></a>Забутий Раб

[До статті бестіарію](#enemy-enemy_forgotten_slave)

#### <a id="intent-enemy_forgotten_slave.intent.a"></a>A. Ривок кайданами

[![Забутий Раб рветься вперед, виставивши кулак](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_shackle_lunge.webp)](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_shackle_lunge.webp)

**Опис.** Бранець різко скорочує дистанцію й б’є кулаком у кайданах.

**Відома історія.** Кайдани належать до підтвердженого образу Раба. Хто їх надів, ще невідомо.

**Ігровий ефект.** Завдає 10 шкоди.

#### <a id="intent-enemy_forgotten_slave.intent.b"></a>B. Удар ланцюгом

[![Забутий Раб розмахує коротким ланцюгом](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_chain_strike.webp)](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_chain_strike.webp)

**Опис.** Раб замахується вільним кінцем обірваного ланцюга.

**Відома історія.** Обірвані ланки лишилися на кайданах Раба. Як розірвався ланцюг, поки невідомо.

**Ігровий ефект.** Завдає 8 шкоди.

#### <a id="intent-enemy_forgotten_slave.intent.c"></a>C. Шалений напад

[![Раб виставляє два кулаки для послідовних ударів](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_frenzied_assault.webp)](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave_frenzied_assault.webp)

**Опис.** Раб кидається на героя з двома ударами. Перший розхитує його захист перед другим.

**Відома історія.** Де й коли Раб почав битися таким чином, ще не описано.

**Ігровий ефект.** Завдає 2 × 6 шкоди. Перед другим ударом залишок блоку героя ділиться навпіл з округленням донизу.

#### <a id="intent-enemy_forgotten_slave.intent.d"></a>D. Захист кайданами

[![Між руками Раба натягнутий ланцюг, перед ним видно клинок](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.d.webp)](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.d.webp)

**Опис.** Раб натягує ланцюг між руками, щоб зустріти атаку героя.

**Відома історія.** Використання кайданів як захисту видно на карті. Окрема історія прийому невідома.

**Ігровий ефект.** Дає ворогові 6 блоку.

#### <a id="intent-enemy_forgotten_slave.intent.e"></a>E. Караючий удар

[![Ланцюг Раба б’є в бік круглого щита](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.e.webp)](../game/assets/art/catacombs/overgrown/enemy_forgotten_slave.intent.e.webp)

**Опис.** Спрямований удар ланцюгом, здатний послабити подальший захист героя.

**Відома історія.** Окремої лорної історії цього удару ще немає.

**Ігровий ефект.** Завдає 6 шкоди. Додатковий стан діє, якщо герой втратив HP від удару й вижив. Кісткова неміч зменшує новий блок від карт героя на 25% у двох наступних обмінах.

### <a id="actions-enemy_catacomb_whisper"></a>Катакомбний Шепіт

[До статті бестіарію](#enemy-enemy_catacomb_whisper)

#### <a id="intent-enemy_catacomb_whisper.intent.a"></a>A. Заражений шепіт

[![З профілю димного обличчя тягнеться зеленуватий видих](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_infected_whisper.webp)](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_infected_whisper.webp)

**Опис.** Зі згустку мли долинає шепіт, що залишає Скверну навіть за вдалого захисту.

**Відома історія.** Скверна поширюється, зокрема, через випари. Слів Шепоту і походження його голосу не встановлено. [Лор Скверни](https://app.notion.com/p/42a0a9f138888121bbb9c01d30f76f58)

**Ігровий ефект.** Завдає 6 шкоди. Якщо герой пережив пряму відповідь, додає 1 карту Скверни навіть за повного блоку. Враховується пасив Шепоту.

#### <a id="intent-enemy_catacomb_whisper.intent.b"></a>B. Примарний удар

[![З диму простягаються довгі примарні обриси](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_spectral_strike.webp)](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_spectral_strike.webp)

**Опис.** Силует у млі витягується вперед і вражає героя одним ударом.

**Відома історія.** Природа Шепоту та окрема історія цієї дії ще невідомі.

**Ігровий ефект.** Завдає 9 шкоди.

#### <a id="intent-enemy_catacomb_whisper.intent.c"></a>C. Хвиля гниття

[![Хвиля зеленуватої мли стелиться над підлогою](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_rot_wave.webp)](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper_rot_wave.webp)

**Опис.** Скверна накочується широкою хвилею біля самої підлоги.

**Відома історія.** Мла відповідає відомому прояву Скверни. Як саме Шепіт збирає її в хвилю, не встановлено. [Лор Скверни](https://app.notion.com/p/42a0a9f138888121bbb9c01d30f76f58)

**Ігровий ефект.** Завдає 9 шкоди. Якщо герой втратив HP від удару й вижив, додає 2 карти Скверни. Враховується пасив Шепоту.

#### <a id="intent-enemy_catacomb_whisper.intent.d"></a>D. Примарна завіса

[![Примарне обличчя ховається за шарами диму](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.intent.d.webp)](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.intent.d.webp)

**Опис.** Дим обгортає Шепіт і приховує його обличчя за власним серпанком.

**Відома історія.** Окремої історії завіси в лорі ще немає.

**Ігровий ефект.** Дає ворогові 6 блоку.

#### <a id="intent-enemy_catacomb_whisper.intent.e"></a>E. Дотик мороку

[![Довгий завиток туману тягнеться до героя](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.intent.e.webp)](../game/assets/art/catacombs/overgrown/enemy_catacomb_whisper.intent.e.webp)

**Опис.** Частина мли тягнеться до героя, тоді як основний силует зберігає захисну завісу.

**Відома історія.** Зв’язок між дотиком Шепоту й Гниттям плоті відомий із бою. Його історія в лорі ще не описана.

**Ігровий ефект.** Завдає 3 шкоди. Отримує 3 блоку. Додатковий стан діє, якщо герой пережив удар, навіть за повного блоку. Гниття плоті забирає по 3 HP наприкінці двох наступних обмінів, якщо бій триває. Тики ігнорують блок.

### <a id="actions-enemy_fallen_acolyte"></a>Падший Послушник

[До статті бестіарію](#enemy-enemy_fallen_acolyte)

#### <a id="intent-enemy_fallen_acolyte.intent.a"></a>A. Удар Послушника

[![Послушник простягає відкриту долоню](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_strike.webp)](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_strike.webp)

**Опис.** Послушник викидає руку вперед і спрямовує млу в супротивника.

**Відома історія.** Походження цієї дії та попередній наставник Послушника невідомі.

**Ігровий ефект.** Завдає 8 шкоди, або 10 шкоди, якщо герой не атакував у попередньому обміні.

#### <a id="intent-enemy_fallen_acolyte.intent.b"></a>B. Прикриття обітом

[![Туман утворює круглий заслін перед Послушником](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_vow_guard.webp)](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_vow_guard.webp)

**Опис.** Послушник одночасно прикривається завісою та відповідає ударом.

**Відома історія.** Зміст обіту й походження захисту ще не встановлені.

**Ігровий ефект.** Завдає 6 шкоди, або 8 шкоди, якщо герой не атакував у попередньому обміні. Отримує 4 блоку.

#### <a id="intent-enemy_fallen_acolyte.intent.c"></a>C. Кара

[![Послушник збирає зеленаву млу між піднятою й опущеною руками](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_punishment.webp)](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte_punishment.webp)

**Опис.** Послушник збирає силу між долонями перед своїм найсильнішим ударом.

**Відома історія.** Окремої історії Кари в лорі ще немає.

**Ігровий ефект.** Завдає 11 шкоди, або 15 шкоди, якщо герой не атакував у попередньому обміні.

#### <a id="intent-enemy_fallen_acolyte.intent.d"></a>D. Непорушний обіт

[![Послушник тримає зеленуватий серпанок між долонями](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.d.webp)](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.d.webp)

**Опис.** Послушник зосереджується на обіті й утримує захист навколо себе.

**Відома історія.** Текст обіту й обставини, за яких його склали, ще невідомі.

**Ігровий ефект.** Дає ворогові 8 блоку.

#### <a id="intent-enemy_fallen_acolyte.intent.e"></a>E. Проклятий обіт

[![Послушник простягає долоню до героя, між ними в’ється мла](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.e.webp)](../game/assets/art/catacombs/overgrown/enemy_fallen_acolyte.intent.e.webp)

**Опис.** Послушник спрямовує прокляття, яке послаблює подальші атаки героя.

**Відома історія.** Слова обіту й походження прокляття ще не визначено.

**Ігровий ефект.** Завдає 7 шкоди. Додатковий стан діє, якщо герой пережив удар, навіть за повного блоку. Тління м’язів зменшує вихідну шкоду героя на 20% у двох наступних обмінах.

### <a id="actions-enemy_bone_priest"></a>Кістяний Жрець · спойлер

[До статті бестіарію](#enemy-enemy_bone_priest)

#### <a id="intent-enemy_bone_priest.intent.a"></a>A. Дотик гниття

[![З-під плаща Жерця простягається кістяна рука](../game/assets/art/catacombs/overgrown/enemy_bone_priest_touch_of_rot.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_priest_touch_of_rot.webp)

**Опис.** Жрець простягає руку, оточену зеленавою млою, і завдає одного сильного удару.

**Відома історія.** **Спойлер.** Жрець служить Гнилому Богу. Окреме походження Дотику гниття поки не встановлено.

**Ігровий ефект.** Завдає 16 шкоди.

#### <a id="intent-enemy_bone_priest.intent.b"></a>B. Кістяний оберіг

[![Перед Жерцем підіймаються вигнуті кістяні пластини](../game/assets/art/catacombs/overgrown/enemy_bone_priest_bone_ward.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_priest_bone_ward.webp)

**Опис.** Жрець створює кістяне прикриття й атакує з-за нього.

**Відома історія.** Походження кістяного оберега та його матеріалу ще невідоме.

**Ігровий ефект.** Завдає 7 шкоди. Отримує 3 блоку.

#### <a id="intent-enemy_bone_priest.intent.c"></a>C. Гнів Гнилого Бога

[![Жрець розводить руки над хвилями зеленої мли](../game/assets/art/catacombs/overgrown/enemy_bone_priest_wrath_of_the_rotting_god.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_priest_wrath_of_the_rotting_god.webp)

**Опис.** Жрець здіймає навколо себе Скверну й спрямовує її в героя.

**Відома історія.** **Спойлер.** Жрець поширює силу Нервата після пробудження. Окремої історії цієї атаки ще немає. [Профіль Жерця](https://app.notion.com/p/4370a9f1388881929878c3be65a49c3d)

**Ігровий ефект.** **Спойлер.** Завдає 14 шкоди, або 18 шкоди, якщо намір оголошено у фазі II. Намір, оголошений у фазі II, також додає 1 карту Скверни, якщо герой пережив пряму відповідь, навіть за повного блоку.

#### <a id="intent-enemy_bone_priest.intent.d"></a>D. Темний ритуал

[![Жрець зводить кістяні долоні над зеленавим згустком](../game/assets/art/catacombs/overgrown/enemy_bone_priest.intent.d.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_priest.intent.d.webp)

**Опис.** Жрець прикривається та збирає силу для відкладеного прокляття.

**Відома історія.** **Спойлер.** Після ослаблення печатей Жрець відновив ритуал поширення Скверни. Текст і походження окремого бойового ритуалу поки невідомі. [Профіль Жерця](https://app.notion.com/p/4370a9f1388881929878c3be65a49c3d)

**Ігровий ефект.** Дає ворогові 8 блоку. Готує Гниття плоті для наступної атакувальної дії. Якщо герой пережив її, навіть за повного блоку, він втрачає по 3 HP наприкінці двох наступних обмінів, доки бій триває. Тики ігнорують блок.

#### <a id="intent-enemy_bone_priest.intent.e"></a>E. Подвійне прокляття

[![Жрець простягає руку крізь потік мли](../game/assets/art/catacombs/overgrown/enemy_bone_priest.intent.e.webp)](../game/assets/art/catacombs/overgrown/enemy_bone_priest.intent.e.webp)

**Опис.** Жрець завдає двох послідовних ударів прокляттям.

**Відома історія.** Походження подвійного прокляття в лорі ще не визначене.

**Ігровий ефект.** **Спойлер.** Завдає 2 × 5 шкоди, або 2 × 6 шкоди, якщо намір оголошено у фазі II.

[До змісту](#contents)

## <a id="events"></a>Події

Маршрут вибирає три події з семи. У Hardcore дві з них ризикові. У такій кімнаті герой підтверджує визначений результат або його передбачену заміну, якщо основна дія недоступна. Лікування обмежене максимальним HP. Вилучення карт завжди залишає принаймні одну карту в колоді. [Генерація маршруту](../game/run/RouteGenerator.gd) · [Логіка подій](../game/run/DungeonRun.gd) · [Умови вибору](../game/run/RunChoices.gd)

[Зал Присяг](#event-oath_hall) · [Кістяний Вівтар](#event-bone_altar) · [Забутий Щоденник](#event-forgotten_diary) · [Зламані Печаті](#event-broken_seals) · [Мовчазний Храм](#event-temple) · [Темний Коридор](#event-corridor) · [Тьмяний Струмок](#event-dim_stream)

### <a id="event-oath_hall"></a>Зал Присяг

[![Мечі біля обеліска із Залізним вузлом](../game/assets/art/catacombs/overgrown/oath_hall.webp)](../game/assets/art/catacombs/overgrown/oath_hall.webp)

**Опис.** Біля обеліска стоять мечі тих, хто колись складав тут присягу. На камені ще жевріє знак, а біля основи клубочиться Скверна.

**Відома історія.** На обеліску вирізьблено Залізний вузол Ардека. Імена тих, хто залишив мечі, та обставини занепаду зали невідомі. [Ілюстрація обеліска](art/audits/v1.0/reviews/oath_hall.md)

**Ігровий ефект · спойлер.** «Прийняти» додає 1 карту Скверни й дає +1 ЕН на початку кожного з перших двох ходів наступного бою. «Відмовитися» не має ефекту. У ризиковій кімнаті герой мусить прийняти присягу.

### <a id="event-bone_altar"></a>Кістяний Вівтар

[![Кістяний вівтар із кинджалом і запаленою свічкою](../game/assets/art/catacombs/overgrown/bone_altar.webp)](../game/assets/art/catacombs/overgrown/bone_altar.webp)

**Опис.** Під кам’яним склепінням стоїть вівтар із людських кісток. Поряд зі свічкою лежить ритуальний кинджал.

**Відома історія.** Вівтар приймає жертву кров’ю. Хто його спорудив, кому його присвячено й чи має він стосунок до Жерця, ще не встановлено.

**Ігровий ефект · спойлер.** «Пожертвувати» коштує 4 HP у Hardcore й вилучає 1 звичайну карту на вибір. «Пройти» додає 1 карту Скверни. У ризиковій кімнаті герой мусить пожертвувати, а якщо бракує HP чи допустимої карти, гра застосовує «Пройти». Безпечне «Пройти повз» доступне лише у внутрішньому профілі Easy.

### <a id="event-forgotten_diary"></a>Забутий Щоденник

[![Розгорнутий щоденник із чорнильним знаком і кресленням арки](../game/assets/art/catacombs/overgrown/forgotten_diary.webp)](../game/assets/art/catacombs/overgrown/forgotten_diary.webp)

**Опис.** На камені лежить щоденник попереднього мандрівника. У начерках арок і проходів проступають сліди Скверни.

**Відома історія.** На лівій сторінці намальовано «Поширення волі», спотворений знак Нервата. Ім’я автора, причина появи знака і доля мандрівника невідомі. [Ілюстрація щоденника](art/audits/v1.0/reviews/forgotten_diary.md)

**Ігровий ефект · спойлер.** «Прочитати» додає 2 карти Скверни у Hardcore й відкриває вибір нагороди. «Залишити» не має ефекту. У ризиковій кімнаті читання обов’язкове. Під час внутрішніх тестів на Easy або Normal читання додає 1 карту Скверни.

[До каталогу нагород](#rewards)

### <a id="event-broken_seals"></a>Зламані Печаті

[![Кам’яна брама з тріщинами й висіченими знаками](../game/assets/art/catacombs/overgrown/broken_seals.webp)](../game/assets/art/catacombs/overgrown/broken_seals.webp)

**Опис.** В одній зі стародавніх брам розкололася захисна печать. Із тріщин сочиться Скверна.

**Відома історія.** Печаті стримували силу ув’язненого Нервата. На цій брамі вирізьблено знаки Ардека, Веларни, Елтари, Іссари, Доргара, Морвена, Осхета й Таргона. Причина пошкодження конкретної брами поки невідома. [Пролог, сцена 08](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md#сцена-08-ослаблення-печатей) · [Ілюстрація брами](art/audits/v1.0/reviews/broken_seals.md)

**Ігровий ефект · спойлер.** «Торкнутись» додає 2 карти Скверни й дає +2 шкоди кожній атаці героя в наступному бою. «Ігнорувати» віднімає 1 шкоду від кожної атаки героя в наступному бою, до мінімуму 0. У ризиковій кімнаті дотик обов’язковий. Безпечне «Пройти повз» доступне лише у внутрішньому профілі Easy.

### <a id="event-temple"></a>Мовчазний Храм

[![Статуя в храмовій ніші, оточена свічками](../game/assets/art/catacombs/overgrown/temple.webp)](../game/assets/art/catacombs/overgrown/temple.webp)

**Опис.** Перед статуєю в ніші горять свічки. Герой може помолитися й очистити частину колоди від Скверни.

**Відома історія.** Над статуєю видно «Промінь очищення» Елтари, Богині Незгасного Світла. Хто підтримує вогонь і коли збудовано храм, ще невідомо. [Ілюстрація храму](art/audits/v1.0/reviews/temple.md)

**Ігровий ефект · спойлер.** «Помолитися» коштує 4 HP у Hardcore й автоматично вилучає 1 карту Скверни. «Пройти повз» не має ефекту. У ризиковій кімнаті герой мусить помолитися, якщо це можливо, інакше він проходить повз без втрат.

### <a id="event-corridor"></a>Темний Коридор

[![Темний прохід за залізними ґратами](../game/assets/art/catacombs/overgrown/corridor.webp)](../game/assets/art/catacombs/overgrown/corridor.webp)

**Опис.** Короткий прохід за ґратами веде глибше в катакомби. З-за повороту може вийти ворог.

**Відома історія.** Історія ґрат, призначення проходу й особа тих, хто ним користувався, поки невідомі.

**Ігровий ефект · спойлер.** «Короткий шлях» додає 1 карту Скверни й запускає бій з резервним ворогом. На початку першого ходу цього бою герой отримує +1 ЕН. У Hardcore коридор завжди ризиковий, якщо випав на маршруті. «Безпечний обхід» доступний лише у внутрішньому профілі Easy.

### <a id="event-dim_stream"></a>Тьмяний Струмок

[![Низький струмок між камінням і склепіннями катакомб](../game/assets/art/catacombs/overgrown/dim_stream.webp)](../game/assets/art/catacombs/overgrown/dim_stream.webp)

**Опис.** Між камінням тече прохолодна вода. У відблисках біля берега видно темні домішки.

**Відома історія.** Відомо, що Скверна поширюється через середовище. Джерело води й момент, коли вона стала небезпечною, ще невідомі. [Лор Скверни](https://app.notion.com/p/42a0a9f138888121bbb9c01d30f76f58)

**Ігровий ефект · спойлер.** «Напитися» відновлює до 5 HP й додає 1 карту Скверни навіть за повного здоров’я. «Обійти» не має ефекту. У ризиковій кімнаті герой мусить напитися.

[До змісту](#contents)

## <a id="rewards"></a>Нагороди

Нагороди відкриваються після звичайної перемоги або після читання [Забутого Щоденника](#event-forgotten_diary). У чинному демо доступні позиції лежать сорочкою догори. Гравець відкриває одну й підтверджує її. Активна нагорода додає карту до колоди. Пасивне спорядження та разові ефекти спрацьовують за власними правилами. [Дані нагород](../game/data/content/rewards.json) · [Вікно нагород](../game/ui/RunRewardCards.gd)

**Карти до колоди.** [Посилений Удар](#reward-blade) · [Темна Рішучість](#reward-dark_resolve) · [Посилений Захист](#reward-empowered_defend) · [Заборонений Прийом](#reward-forbidden_technique) · [Таранний удар](#reward-lab_break_stance) · [Контрудар](#reward-lab_counterstrike) · [Рішучий Натиск](#reward-lab_decisive_charge) · [Глибокий Поріз](#reward-lab_deep_cut) · [Травмуючий Удар](#reward-lab_injuring_strike) · [Зрив замаху](#reward-lab_interrupting_strike) · [Пробивний Удар](#reward-lab_piercing_strike) · [Клятвений Удар](#reward-oath_strike) · [Стриманий Крок](#reward-restrained_step) · [Крок Назад](#reward-step_back)

**Спорядження та разові ефекти.** [Гірке Зілля](#reward-bitter_potion) · [Знак Витримки](#reward-endurance_mark) · [Заборонений Ритуал](#reward-forbidden_ritual) · [Порожній Погляд](#reward-hollow_gaze) · [Сувій Очищення](#reward-purification_scroll) · [Очищений Обіт](#reward-purified_vow) · [Зілля Крові](#reward-rest)

### <a id="reward-bitter_potion"></a>Гірке Зілля

[![Присадкуватий флакон із жовтуватою рідиною](../game/assets/art/catacombs/overgrown/bitter_potion.webp)](../game/assets/art/catacombs/overgrown/bitter_potion.webp)

**Разовий ефект.**

**Опис.** Гірке зілля у низькому флаконі. Лікування супроводжується зараженням.

**Відома історія.** Автор рецепта, склад і причина зараження ще невідомі.

**Ігровий ефект.** Одразу відновлює до 10 HP і додає 1 карту Скверни, навіть коли лікувати нічого.

### <a id="reward-blade"></a>Посилений Удар

[![Сталевий меч із червонуватим відблиском](../game/assets/art/catacombs/overgrown/empowered_strike.webp)](../game/assets/art/catacombs/overgrown/empowered_strike.webp)

**Карта до колоди.**

**Опис.** Знахідка, що додає до колоди сильніший удар мечем.

**Відома історія.** Походження клинка й джерело посилення ще невідомі.

**Ігровий ефект.** Додає до колоди карту [«Посилений Удар»](#card-empowered_strike). Її розіграш за 1 ЕН завдає 9 шкоди.

### <a id="reward-dark_resolve"></a>Темна Рішучість

[![Закута в лати рука стискає плащ](../game/assets/art/catacombs/overgrown/dark_resolve.webp)](../game/assets/art/catacombs/overgrown/dark_resolve.webp)

**Карта до колоди.**

**Опис.** Нагорода додає в колоду можливість прийняти Скверну заради кращого добору.

**Відома історія.** Обставини, за яких виникла Темна Рішучість, ще не описані. [Історія карти](#card-dark_resolve)

**Ігровий ефект.** Додає карту [«Темну Рішучість»](#card-dark_resolve). Її розіграш за 0 ЕН дає 1 карту Скверни зараз і 2 додаткові карти на початку наступного ходу в межах ліміту добору.

### <a id="reward-empowered_defend"></a>Посилений Захист

[![Видовжений щит із металевими накладками](../game/assets/art/catacombs/overgrown/empowered_defend.webp)](../game/assets/art/catacombs/overgrown/empowered_defend.webp)

**Карта до колоди.**

**Опис.** Нагорода за посилений щитовий захист.

**Відома історія.** Хто виготовив щит і кому він належав, ще невідомо.

**Ігровий ефект.** Додає карту [«Посилений Захист»](#card-empowered_defend). Її розіграш за 1 ЕН дає 8 блоку.

### <a id="reward-endurance_mark"></a>Знак Витримки

[![Амулет зі знаком Залізного вузла](../game/assets/art/catacombs/overgrown/endurance_mark.webp)](../game/assets/art/catacombs/overgrown/endurance_mark.webp)

**Пасивне спорядження.**

**Опис.** Амулет, що прикриває героя від першого ворожого удару в бою.

**Відома історія.** На металі є Залізний вузол Ардека, Бога Залізної Клятви. Відомостей про майстра й попереднього власника амулета немає. [Ілюстрація амулета](art/audits/v1.0/reviews/endurance_mark.md)

**Ігровий ефект.** Пасивне спорядження. У кожному бою зменшує шкоду першого ворожого удару на 2 до врахування блоку, до мінімуму 0. Ворожа захисна дія без ударів його не витрачає.

### <a id="reward-forbidden_ritual"></a>Заборонений Ритуал

[![Кам’яна ритуальна чаша з темним вмістом](../game/assets/art/catacombs/overgrown/forbidden_ritual.webp)](../game/assets/art/catacombs/overgrown/forbidden_ritual.webp)

**Разовий ефект.**

**Опис.** Ритуальна чаша, пов’язана з очищенням ціною здоров’я.

**Відома історія.** Походження обряду, причина заборони й ті, хто його виконували, ще невідомі.

**Ігровий ефект.** За 4 HP автоматично вилучає до 2 карт Скверни, залишаючи принаймні одну карту в колоді. Потрібні хоча б одна допустима ціль і понад 4 HP.

### <a id="reward-forbidden_technique"></a>Заборонений Прийом

[![Лицар підносить клинок на тлі зеленавого серпанку](../game/assets/art/catacombs/overgrown/forbidden_technique.webp)](../game/assets/art/catacombs/overgrown/forbidden_technique.webp)

**Карта до колоди.**

**Опис.** Нагорода відкриває доступ до потужної атаки зі Скверною.

**Відома історія.** Хто вигадав або заборонив цей прийом, ще не встановлено. [Історія карти](#card-forbidden_technique)

**Ігровий ефект.** Додає карту [«Заборонений Прийом»](#card-forbidden_technique). Її розіграш за 2 ЕН завдає 20 шкоди та додає 1 карту Скверни.

### <a id="reward-hollow_gaze"></a>Порожній Погляд

[![Безбарвне обличчя з порожніми очницями в диму](../game/assets/art/catacombs/overgrown/hollow_gaze.webp)](../game/assets/art/catacombs/overgrown/hollow_gaze.webp)

**Разовий ефект.**

**Опис.** Примарний погляд із туману, який залишає на героєві слід Скверни.

**Відома історія.** Особу зображеного обличчя і зв’язок цього явища з Катакомбним Шепотом не встановлено.

**Ігровий ефект.** Одразу додає 1 карту Скверни.

### <a id="reward-lab_break_stance"></a>Таранний удар

[![Лицар наступає з виставленим щитом](../game/assets/art/catacombs/overgrown/lab_break_stance.webp)](../game/assets/art/catacombs/overgrown/lab_break_stance.webp)

**Карта до колоди.**

**Опис.** Нагорода за прийом, що зменшує новий блок ворога.

**Відома історія.** Окремої історії нагороди та походження прийому ще немає.

**Ігровий ефект.** Додає карту [«Таранний удар»](#card-lab_break_stance). Її розіграш за 1 ЕН завдає 4 шкоди та зменшує новий блок ворога на 50% протягом поточного й наступного обмінів. Діє навіть за повного блоку.

### <a id="reward-lab_counterstrike"></a>Контрудар

[![Лицар із круглим щитом готує відповідь мечем](../game/assets/art/catacombs/overgrown/lab_counterstrike.webp)](../game/assets/art/catacombs/overgrown/lab_counterstrike.webp)

**Карта до колоди.**

**Опис.** Нагорода за прийом, який поєднує відповідний удар і захист.

**Відома історія.** Контратаки властиві Вартовому. Окремої історії отримання цього прийому ще немає. [Історія карти](#card-lab_counterstrike)

**Ігровий ефект.** Додає карту [«Контрудар»](#card-lab_counterstrike). Її розіграш за 1 ЕН завдає 3 шкоди, або 6 проти оголошеного атакувального наміру, а потім дає 3 блоку.

### <a id="reward-lab_decisive_charge"></a>Рішучий Натиск

[![Лицар наступає із мечем і круглим щитом](../game/assets/art/catacombs/overgrown/lab_decisive_charge.webp)](../game/assets/art/catacombs/overgrown/lab_decisive_charge.webp)

**Карта до колоди.**

**Опис.** Нагорода, що додає до колоди сильний удар із невеликим блоком.

**Відома історія.** Окремої історії наступу чи походження нагороди ще немає.

**Ігровий ефект.** Додає карту [«Рішучий Натиск»](#card-lab_decisive_charge). Її розіграш за 2 ЕН завдає 13 шкоди й потім дає 2 блоку.

### <a id="reward-lab_deep_cut"></a>Глибокий Поріз

[![Меч біля розсіченої тканини й обладунку](../game/assets/art/catacombs/overgrown/lab_deep_cut.webp)](../game/assets/art/catacombs/overgrown/lab_deep_cut.webp)

**Карта до колоди.**

**Опис.** Нагорода за прийом, після якого поранення продовжує забирати здоров’я.

**Відома історія.** Хто навчив героя завдавати такого порізу, ще невідомо.

**Ігровий ефект.** Додає карту [«Глибокий Поріз»](#card-lab_deep_cut). Її розіграш за 1 ЕН завдає 4 шкоди. Якщо удар зняв HP, ворог втрачає по 3 HP наприкінці двох наступних обмінів, доки триває бій.

### <a id="reward-lab_injuring_strike"></a>Травмуючий Удар

[![Клинки перетинаються біля латного передпліччя](../game/assets/art/catacombs/overgrown/lab_injuring_strike.webp)](../game/assets/art/catacombs/overgrown/lab_injuring_strike.webp)

**Карта до колоди.**

**Опис.** Нагорода за удар, що послаблює відповідь пораненого ворога.

**Відома історія.** Окремої історії отримання та походження прийому ще немає.

**Ігровий ефект.** Додає карту [«Травмуючий Удар»](#card-lab_injuring_strike). Її розіграш за 1 ЕН завдає 4 шкоди. Якщо удар зняв HP, ворог завдає на 20% менше шкоди в поточному й наступному обмінах.

### <a id="reward-lab_interrupting_strike"></a>Зрив замаху

[![Клинок перехоплює підняту руку супротивника](../game/assets/art/catacombs/overgrown/lab_interrupting_strike.webp)](../game/assets/art/catacombs/overgrown/lab_interrupting_strike.webp)

**Карта до колоди.**

**Опис.** Нагорода за прийом, яким можна зірвати підготовлене посилення.

**Відома історія.** Походження цього прийому ще не описане.

**Ігровий ефект.** Додає карту [«Зрив замаху»](#card-lab_interrupting_strike). Її розіграш за 1 ЕН завдає 5 шкоди та скасовує підготовку ворога навіть за повного блоку. Базова дія ворога лишається.

### <a id="reward-lab_piercing_strike"></a>Пробивний Удар

[![Лицар робить спрямований випад зі щитом](../game/assets/art/catacombs/overgrown/lab_piercing_strike.webp)](../game/assets/art/catacombs/overgrown/lab_piercing_strike.webp)

**Карта до колоди.**

**Опис.** Нагорода за удар, що відкриває ціль для наступних атак.

**Відома історія.** Окрема історія отримання та походження прийому ще невідомі.

**Ігровий ефект.** Додає карту [«Пробивний Удар»](#card-lab_piercing_strike). Її розіграш за 1 ЕН завдає 4 шкоди. Якщо удар зняв HP, подальші атаки героя завдають на 25% більше шкоди в поточному й наступному обмінах.

### <a id="reward-oath_strike"></a>Клятвений Удар

[![Лицар заносить меч для удару](../game/assets/art/catacombs/overgrown/oath_strike.webp)](../game/assets/art/catacombs/overgrown/oath_strike.webp)

**Карта до колоди.**

**Опис.** Нагорода додає атаку, силу якої підвищує активна клятва разом із захистом.

**Відома історія.** Відомо, що клятви Носіїв дали їм частину божественної сили. Коли виник цей бойовий прийом, ще не встановлено. [Історія карти](#card-oath_strike)

**Ігровий ефект.** Додає карту [«Клятвений Удар»](#card-oath_strike). Її розіграш за 1 ЕН завдає 6 шкоди або 11 з активною Клятвою Стійкості та хоча б 1 блоком героя перед ударом.

### <a id="reward-purification_scroll"></a>Сувій Очищення

[![Пергамент зі знаком Елтари та рукописними позначками](../game/assets/art/catacombs/overgrown/purification_scroll.webp)](../game/assets/art/catacombs/overgrown/purification_scroll.webp)

**Разовий ефект.**

**Опис.** Сувій із «Променем очищення» в центрі пергаменту.

**Відома історія.** Знак належить Елтарі, Богині Незгасного Світла. Хто написав сувій і що означають бічні позначки, ще невідомо. [Ілюстрація сувою](art/audits/v1.0/reviews/purification_scroll.md)

**Ігровий ефект.** Автоматично вилучає 1 карту Скверни без витрат HP. Потрібна допустима карта Скверни, а після очищення в колоді має залишитися принаймні одна карта.

### <a id="reward-purified_vow"></a>Очищений Обіт

[![Крапля крові над кам’яною плитою зі знаком](../game/assets/art/catacombs/overgrown/purified_vow.webp)](../game/assets/art/catacombs/overgrown/purified_vow.webp)

**Разовий ефект.**

**Опис.** Обряд біля кам’яної плити, для якого герой жертвує здоров’ям.

**Відома історія.** На плиті видно «Промінь очищення» Елтари. Текст обіту, його походження та причина ціни в крові ще не встановлені. [Ілюстрація обіту](art/audits/v1.0/reviews/purified_vow.md)

**Ігровий ефект.** За 3 HP вилучає 1 вибрану карту будь-якого типу, включно зі Скверною. Потрібно понад 3 HP і щонайменше дві карти в колоді.

### <a id="reward-rest"></a>Зілля Крові

[![Флакон із винно-червоною рідиною й золотим знаком](../game/assets/art/catacombs/overgrown/rest.webp)](../game/assets/art/catacombs/overgrown/rest.webp)

**Разовий ефект.**

**Опис.** Лікувальне зілля у круглому флаконі з винно-червоною рідиною.

**Відома історія.** На флаконі нанесено «Відновлену кров», знак Іссари, Богині Живої Крові. Рецепт і походження флакона ще невідомі. [Ілюстрація зілля](art/audits/v1.0/reviews/rest.md)

**Ігровий ефект.** Одразу відновлює до 5 HP, у межах максимального здоров’я героя.

### <a id="reward-restrained_step"></a>Стриманий Крок

[![Воїн із круглим щитом робить стриманий крок](../game/assets/art/catacombs/overgrown/restrained_step.webp)](../game/assets/art/catacombs/overgrown/restrained_step.webp)

**Карта до колоди.**

**Опис.** Нагорода за захисний прийом, який винагороджує обмін з однією атакою.

**Відома історія.** Школа цього прийому та історія нагороди ще не визначені.

**Ігровий ефект.** Додає карту [«Стриманий Крок»](#card-restrained_step). Її розіграш за 1 ЕН дає 5 блоку. За рівно однієї атаки за хід герой добирає 1 додаткову карту на початку наступного ходу в межах спільного ліміту.

### <a id="reward-step_back"></a>Крок Назад

[![Латні чоботи відступають по кам’яній підлозі](../game/assets/art/catacombs/overgrown/step_back.webp)](../game/assets/art/catacombs/overgrown/step_back.webp)

**Карта до колоди.**

**Опис.** Нагорода за відступ, що збільшує наступний добір.

**Відома історія.** Окремої історії цього прийому й нагороди ще немає.

**Ігровий ефект.** Додає карту [«Крок Назад»](#card-step_back). Її розіграш за 1 ЕН дає 3 блоку й 2 додаткові карти на початку наступного ходу в межах спільного ліміту.

[До змісту](#contents)

## <a id="card-backs"></a>Сорочки

### <a id="back-back_player"></a>Сорочка героя

[![Темна сорочка із білим Залізним вузлом](../game/assets/art/catacombs/card_backs/ui/card_back_player.png)](../game/assets/art/catacombs/card_backs/ui/card_back_player.png)

**Опис.** Сорочка колоди героя й закритих карт нагороди.

**Відома історія.** Залізний вузол — знак Ардека. Окремої історії оформлення колоди у світі гри ще немає. [Пролог, сцена 10](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md#сцена-10-священна-клятва)

**Ігровий ефект.** Статистику чи ефекти карт не змінює. У вікні нагород приховує лицьовий бік, доки гравець не відкриє вибрану позицію.

### <a id="back-back_dungeon"></a>Сорочка підземелля

[![Темна сорочка зі світлим розламаним ромбом і чотирма гілками](../game/assets/art/catacombs/card_backs/ui/card_back_dungeon.png)](../game/assets/art/catacombs/card_backs/ui/card_back_dungeon.png)

**Опис.** Оформлення колоди підземелля зі знаком, який повторює мотив «Поширення волі».

**Відома історія.** «Поширення волі» — спотворений знак Нервата. Походження цієї сорочки як предмета у світі гри не визначено. [Знаки Нервата](../game/assets/art/sacred_symbols/nervat/README.md)

**Ігровий ефект.** Позначає колоду підземелля в HUD. Самостійного ефекту не має.

[До змісту](#contents)

## <a id="sources"></a>Джерела правил і лору

- Ефекти й доступність звірено з даними чинного демо та кодом виконання. [Дані карт і контенту](../game/data/content/) · [Правила підземелля](../game/data/dungeons/dungeon_demo_v13_1.json) · [Бойове ядро](../game/battle/Battle.gd) · [Стани](../game/battle/BattleStatuses.gd) · [Українські ігрові назви](../game/localization/uk.po)
- Відомості про світ і персонажів узято з прологу, канонічних розділів авторських матеріалів і підтверджених описів ілюстрацій. [Пролог](art/prologue/Cursed_Dungeon_Prologue_Scenario_v2.1.md) · [Лор світу](https://app.notion.com/p/42a0a9f1388881e8baa0d2dda7337747) · [Персонажі](https://app.notion.com/p/42a0a9f138888191ad28c303cb1dfd08) · [Художні записи](art/README.md)
- Усі зображення взято з чинних ресурсів демо. Активні нагороди використовують той самий арт, що й отримана карта. [План і реєстр ілюстрацій](Cursed_Dungeon_Bestiary_and_Card_Catalog_Plan.md#реєстр-ілюстрацій)
