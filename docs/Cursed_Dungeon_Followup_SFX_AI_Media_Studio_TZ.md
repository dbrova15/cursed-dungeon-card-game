# Cursed Dungeon — ТЗ на звукові ефекти для AI Media Studio

Підготувати сім коротких ефектів для «Забутих Катакомб». Першими згенерувати реакцію героя на ушкодження, «Таранний удар», «Зрив замаху», «Подвійний укус» та «Обітницю». Друга черга — перемога у звичайному бою й читання щоденника. Звуки появи вже підключені для всіх шести ворогів.

## Генерація і формат

- Копіювати кожен англомовний блок як окремий промпт для звукового ефекту. Згенерувати два дублі кожного звуку. Якщо тривалість задається окремо, взяти цільовий діапазон із ТЗ. Довший результат можна обрізати до потрібного діапазону, зберігши атаку й природне затихання.
- Зберегти відчуття близької дії серед кам’яних стін. Достатньо короткого відгуку приміщення. У кліпах — лише потрібна дія, без фонового підземелля, музичної підкладки, кліків інтерфейсу чи розбірливих слів.
- Передати окремі одноразові WAV-файли, PCM 16 біт, 48 кГц. Бойові звуки й папір — моно. «Обітниця» й коротка перемога можуть бути у вузькому стерео, якщо основний акцент добре чути в моно. Зберегти запас до кліпінгу, орієнтир для піків — до −3 dBFS. Звести відносну гучність на тлі гри.
- Для дублів додати `_a` та `_b` перед `.wav`. Відібраний варіант зберегти з основним іменем із цього ТЗ. Для передачі достатньо ZIP із фінальними WAV і короткого списку із зазначенням моделі, варіанта та seed, якщо він доступний.

## Перша черга

### 1. Герой отримує ушкодження

**Файл** `hero_hurt.wav` · **0,25–0,45 с** · моно

**Момент у грі** — після прямої втрати HP від удару, включно з ударом крізь частковий блок. Один короткий відгук за обмін. За повного блоку достатньо звуку щита. Періодичне «Гниття плоті» не запускає цей ефект.

**На відбір** — сухий уривчастий видих крізь зуби, за ним тихий рух шкіри або обладунку. Реакція має читатися поруч із металевим контактом у міксі. У другому дублі зробити видих трохи глухішим.

```text
Single close-miked medieval combat hurt reaction, about 0.35 seconds. A short involuntary breath forced through clenched teeth, with a faint shift of worn leather armor underneath. Restrained and human, with a low short stone-room reflection. Immediate onset and a clean decay. No words, scream, weapon impact, heartbeat, background ambience, or music.
```

### 2. «Таранний удар»

**Файл** `shield_bash_hit.wav` · **0,35–0,60 с** · моно

**Момент у грі** — контакт зіграного «Таранного удару» (`lab_break_stance`). Важливий ефект картки — порушення стійки, яке може спрацювати навіть крізь блок.

**На відбір** — масивний поштовх плоскою поверхнею щита. Спочатку глухий контакт дерева з обладунком, одразу після нього короткий брязкіт металевої окантовки. У другому дублі зробити дерево виразнішим. Порівняти з чинним `shield_block.wav`.

```text
One heavy offensive bash from a medieval wooden shield with a worn iron rim, about 0.45 seconds. Immediate blunt wooden thud against armored weight, followed by one short loose iron rattle. A close body-weight shove in a small stone crypt, with a dry finish. No blade swing, metallic clang burst, voices, footsteps, or music.
```

### 3. «Зрив замаху»

**Файл** `enemy_preparation_interrupt.wav` · **0,30–0,55 с** · моно

**Момент у грі** — «Зрив замаху» (`lab_interrupting_strike`) фактично скасовує наявну підготовку, наприклад бонус від «Темного ритуалу» Кістяного Жерця. Якщо підготовки немає, лишається звичайний звук удару. Базова дія ворога все одно виконується.

**На відбір** — короткий звук натягу, який зненацька обривається на сухому клацанні. Зробити акцент поверх чинного удару мечем. Для другого дубля взяти сухий тріск замість металевого клацання.

```text
Single short cue for interrupting a prepared action in a grounded medieval dark-fantasy game, about 0.40 seconds. A very brief rising tension scrape cuts off abruptly at one dry metallic snap, then falls quiet. Tight and close, with almost no reverb. Make it distinct from a sword hit. No explosion, spell flourish, synth beep, voice, or music.
```

### 4. «Подвійний укус» Кістяного Пса

**Файл** `bone_hound_double_bite.wav` · **0,40–0,65 с** · моно

**Момент у грі** — виконання дії A «Подвійний укус» Кістяного Пса. Обидва клацання — в одному кліпі. Укус чути, навіть якщо щит поглинув шкоду. Звук втрати HP героя додається лише за фактичного ушкодження.

**На відбір** — два сухі клацання кістяної щелепи з паузою близько 120–180 мс між акцентами. Друге трохи важче. Перевірити, що на тлі бою можна розрізнити обидва клацання. У другому дублі спробувати довшу паузу в межах діапазону.

```text
One close two-bite attack from an undead skeletal hound, about 0.50 seconds. Exactly two distinct dry bone-jaw snaps, about 150 milliseconds apart. The second bite closes slightly harder. A tiny harsh breath may sit between the snaps. Tight stone-crypt acoustics. No growl, bark, wet gore, extra clicks, or music.
```

### 5. «Обітниця»

**Файл** `vow_empower.wav` · **0,65–1,05 с** · моно або вузьке стерео

**Момент у грі** — «Обітницю» (`vow`) зіграно під час розв’язання підготовленого ряду, і герой отримав посилення наступної атаки. Акцент потрібен у момент отримання бонусу.

**На відбір** — один тихий зібраний акорд на видиху, на кшталт короткого відгуку каплиці. Порівняти нові дублі з коротким уривком `sacred_oath_activate.wav` з оновленого архіву. Вибрати той, який краще чути у бою окремо від молитви Послушника та звуку очищення Скверни.

```text
Short sacred empowerment cue for a medieval knight's oath, about 0.85 seconds. A quiet breath opens into one low wordless choral chord, with a gentle lift and a quick stone-chapel decay. Intimate, solemn, and steady. Keep the chord compact for frequent gameplay use. No spoken prayer, melody, percussion, bells, or orchestral swell.
```

## Друга черга

### 6. Перемога у звичайному бою

**Файл** `battle_victory_short.wav` · **0,65–1,05 с** · моно або вузьке стерео

**Момент у грі** — звичайного ворога переможено, і відкривається вибір нагороди. Один сигнал на бій. Фінальна фанфара лишається окремим сигналом перемоги над босом.

**На відбір** — тихий короткий акцент «бій завершено». Невеликий дотик металу та дві приглушені ноти, друга з відчуттям завершення. Порівняти з `victory_stinger.wav` і `reward_claim.wav`, щоб кожен момент мав свій характер.

```text
Understated dark-fantasy combat victory cue, about 0.85 seconds. A small worn-metal tap and a soft two-note resolution on muted low strings, warm but subdued. It should feel like the moment a tense fight ends and the room goes quiet. Short clean tail. No brass fanfare, drums, cheering, loot jingle, or background music.
```

### 7. «Забутий Щоденник»

**Файл** `forgotten_diary_page_turn.wav` · **0,55–0,90 с** · моно

**Момент у грі** — застосовано «Прочитати» (`forgotten_diary` → `read`), зокрема при підтвердженні примусового читання. Сам показ події й варіант «Залишити» не запускають шелест.

**На відбір** — один неквапний рух цупкої старої сторінки. На початку ледве чутно напруження палітурки, а в кінці — сухий дотик аркуша. Перевірити поруч зі звуком перевороту карти та отримання Скверни.

```text
One close page turn in a thick forgotten medieval diary, about 0.70 seconds. A very light creak from the old binding, one brittle parchment sheet lifting and slowly turning, then a small soft landing. Textured, quiet, and intimate, in a stone crypt. No multiple pages, playing-card flick, paper tear, whisper, or music.
```

## Перевірка перед передачею

1. Прослухати кожен дубль соло й на тлі катакомб на помірній гучності. Відбракувати варіанти з обрізаною атакою, цифровими клацаннями, чутним шумом або надто довгим хвостом.
2. Перевірити пари в міксі. Ушкодження героя має читатися поверх часткового блоку. «Таранний удар» і «Зрив замаху» мають різнитися за основним акцентом. В укусі мають залишатися два клацання.
3. Зіставити «Обітницю» з молитвою Послушника, коротку перемогу з фанфарою, сторінку щоденника з переворотом карти. У кожній парі за першим акцентом має бути зрозуміло, яка ігрова подія відбулася.

Для прослуховування брати чинні файли катакомб разом із вихідним набором. [Ігрові аудіоресурси](../game/assets/audio/catacombs/). Оновлений вихідний пакет SFX зберігається окремо як `Cursed-Dungeon-Godot-SFX (2).zip`.
