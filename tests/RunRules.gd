extends RefCounted

const P := DungeonRun.Phase
const FOE := "enemy_rotting_guard"
var check: Callable

func _init(assertion: Callable):
	check = assertion

func verify() -> void:
	check.call(Registry.cards_by_id.size() == 13 and Registry.enemies_by_id.size() == 6
		and Registry.events_by_id.size() == 7 and Registry.rewards_by_id.size() == 14, "Повний пакет v11")
	validate_data()
	check_routes()
	check_intent_streaks()
	check_events()
	check_rewards()
	check_corruption_confirmation()
	check_escape()

func validate_data() -> void:
	var rules := Registry.get_dungeon("cursed_dungeon").duplicate(true)
	var pack := {"cards":Registry.cards_by_id, "enemies":Registry.enemies_by_id, "events":Registry.events_by_id.duplicate(true),
		"oaths":Registry.oaths_by_id, "rewards":Registry.rewards_by_id}
	var hero := Registry.get_player_archetype("oathbearer").duplicate(true)
	hero.starting_deck[0].card_id = "missing_card"
	var diagnostic := ContentCheck.validate(pack, {"archetypes":[hero]}, rules, Registry.difficulty_profiles)
	check.call("missing_card" in diagnostic and "starting_deck" in diagnostic, "Відхилено невідому стартову карту")
	hero.starting_deck[0].card_id = "strike"
	pack.events.temple.erase("fallback")
	diagnostic = ContentCheck.validate(pack, {"archetypes":[hero]}, rules, Registry.difficulty_profiles)
	check.call(diagnostic == "events.json · temple · fallback", "Відхилено примусову дію без альтернативи")
	pack.events.temple.fallback = "leave"
	rules.rewards.pop_back()
	diagnostic = ContentCheck.validate(pack, {"archetypes":[hero]}, rules, Registry.difficulty_profiles)
	check.call(diagnostic == "dungeon_demo_v11.json · rewards", "Відхилено неповний пакет нагород")

func check_routes() -> void:
	var templates := {}
	var positions := {}
	var valid := true
	var replayed := true
	for level in ContentCheck.PROFILES:
		for run_seed in 128:
			var r := DungeonRun.new()
			r.start(run_seed, level)
			var shape := ""
			var actual := ""
			var visited := {}
			var risky := 0
			for i in r.route.size():
				var entry := r.route[i]
				visited[entry.id] = true
				if entry.kind == "event":
					shape += "E"
					actual += "B" if entry.id == "corridor" else "E"
					risky += int(entry.risky)
					if entry.id == "corridor":
						valid = valid and entry.risky == (level != "easy")
						positions["%d:%s" % [i, route_shape(r)]] = true
				else:
					shape += "F" if entry.kind == "boss" else "B"
					actual += shape[-1]
			templates[shape] = true
			valid = (valid and ContentCheck.valid_template(shape) and visited.size() == 8
				and r.route.back().id == "enemy_bone_priest" and r.reserve_enemy not in visited
				and risky == int(r.profile.risky_event_count) and RouteGenerator.longest_battle_streak(actual) <= 3)
			if run_seed == 77:
				var replay := DungeonRun.new()
				replay.start(run_seed, level)
				replayed = (replayed and r.route == replay.route and r.face == replay.face
					and r.battle.deck.draw_pile == replay.battle.deck.draw_pile and r.cards.size() == 14 and r.hero.hp == 32)
	check.call(templates.size() == 4 and positions.size() == 6 and valid, "384 маршрути · чотири шаблони, шість позицій, квоти й унікальність")
	check.call(replayed, "Seed відтворює маршрут, першу колоду та намір всіх режимів")
	for level: String in ContentCheck.PROFILES:
		var final_run := DungeonRun.new()
		final_run.start(19, level)
		final_run.room = 6
		final_run.next_room()
		check.call(final_run.current_room().kind == "boss" and final_run.battle.enemy.id == "enemy_bone_priest"
			and final_run.battle.hp == 30 and final_run.battle.seal and not final_run.can_escape()
			and not Registry.get_dungeon("cursed_dungeon").enemies.has("enemy_bone_priest"),
			"Маршрут відкриває того самого мінібоса у восьмій кімнаті · " + level)
	var run := DungeonRun.new()
	run.start(11)
	var revision := run.revision
	check.call(not run.start(12, "unknown") and run.revision == revision, "Некоректний режим відхилено без зміни забігу")
	run.finish_roll(run.roll_id - 1)
	check.call(run.phase == P.ROLL_INTENT, "Застарілий кубик не відкриває руку")

func check_intent_streaks() -> void:
	var replayed := true
	for id in Registry.enemies_by_id:
		var trace := intent_trace(id, 19)
		check.call(trace.valid and trace.saw_pair, "Наміри збігаються з d6 та не повторюються тричі · " + id)
		replayed = replayed and trace.faces == intent_trace(id, 19).faces
	check.call(replayed, "Однаковий seed відтворює послідовність обмежених кидків")
	var first_faces := {}
	var reset := true
	for seed in 64:
		var run := DungeonRun.new()
		run.start(seed)
		run.face = 1
		run.finish_roll(run.roll_id)
		run.roll_intent()
		run.face = 2
		run.finish_roll(run.roll_id)
		reset = reset and run.intent_streak == 2
		run.encounter(FOE)
		reset = reset and run.intent_streak == 0 and run.last_intent_action == -1
		first_faces[run.face] = true
	check.call(reset and first_faces.size() == 6, "Новий бій скидає серію й відновлює всі шість граней")

func intent_trace(enemy: String, run_seed: int) -> Dictionary:
	var run := DungeonRun.new()
	run.start(run_seed)
	run.encounter(enemy)
	var previous := -1
	var consecutive := 0
	var saw_pair := false
	var valid := true
	var faces := PackedInt32Array()
	for round_number in 192:
		var action := (run.face - 1) >> 1
		consecutive = consecutive + 1 if action == previous else 1
		previous = action
		saw_pair = saw_pair or consecutive == 2
		valid = valid and run.face >= 1 and run.face <= 6 and consecutive <= 2
		var before := run.intent_streak
		run.finish_roll(run.roll_id - 1)
		valid = valid and run.intent_streak == before and run.phase == P.ROLL_INTENT
		run.finish_roll(run.roll_id)
		valid = (valid and run.intent_streak == consecutive and run.battle.round_number == round_number + 1
			and run.battle.intent.name == run.battle.enemy.actions[action].name)
		faces.append(run.face)
		run.roll_intent()
	return {"valid":valid, "saw_pair":saw_pair, "faces":faces}

func route_shape(r: DungeonRun) -> String:
	var shape := ""
	for entry in r.route:
		shape += {"battle":"B","event":"E","boss":"F"}[entry.kind]
	return shape

func event_run(id: String, level := "normal", risky := false, hp := 32, extra_corruption := 0) -> DungeonRun:
	var run := DungeonRun.new()
	run.start(77, level)
	run.hero.hp = hp
	run.add_corruption(extra_corruption)
	run.route[1] = {"kind":"event","id":id,"risky":risky}
	run.route[2] = {"kind":"battle","id":FOE}
	run.next_room()
	return run

func send(run: DungeonRun, action: String, arg: Variant = null) -> bool:
	return run.command(action, arg, run.revision)

func check_events() -> void:
	var hall := event_run("oath_hall")
	send(hall, "event", "accept")
	hall.finish_roll(hall.roll_id)
	check.call(hall.hero.energy == 4 and hall.cards.count("corruption") == 1, "Зал дає Скверну та перший бонус")
	hall.battle.begin_turn(0)
	check.call(hall.hero.energy == 4, "Зал дає другий бонус тільки цьому бою")
	hall.battle.begin_turn(0)
	check.call(hall.hero.energy == 3, "Бонуси Залу закінчилися")
	var early := event_run("oath_hall")
	send(early, "event", "accept")
	early.finish_roll(early.roll_id)
	early.route[3] = {"kind":"battle","id":FOE}
	send(early, "keep", [])
	send(early, "escape")
	send(early, "flee")
	early.finish_roll(early.roll_id)
	check.call(early.hero.energy == 3, "Рання втеча гасить другий бонус Залу")

	var altar := event_run("bone_altar", "normal", true, 3)
	check.call(altar.room == 2 and altar.hero.hp == 3 and altar.cards.size() == 15
		and altar.route[1].risky and altar.cards.back() == "corruption", "Смертельна примусова пожертва: лише Скверна")
	altar = event_run("bone_altar", "normal", true, 4, 1)
	var version := altar.revision
	check.call(altar.phase == P.TARGET and not send(altar, "back") and not send(altar, "target", [14])
		and altar.revision == version and altar.hero.hp == 4, "Примусовий Вівтар вимагає звичайну карту")
	check.call(send(altar, "target", [0]) and altar.hero.hp == 1 and altar.cards.count("corruption") == 1, "Вівтар атомарно видаляє звичайну карту")
	var optional := event_run("bone_altar", "easy")
	var starting := optional.cards.duplicate()
	check.call(send(optional, "event", "sacrifice") and send(optional, "back") and optional.phase == P.EVENT
		and optional.hero.hp == 32 and optional.cards == starting and "leave" in optional.event_choice_ids(), "Назад і безпечний вихід Вівтаря")
	var temple := event_run("temple", "hardcore", true, 5)
	check.call(temple.room == 2 and temple.hero.hp == 5 and temple.cards.size() == 14, "Храм без Скверни пропускає дію")
	temple = event_run("temple", "hardcore", true, 5, 1)
	check.call(temple.room == 2 and temple.phase == P.ROLL_INTENT and temple.hero.hp == 1
		and temple.cards.size() == 14 and temple.cards.count("corruption") == 0, "Примусовий Храм очищує Скверну автоматично")

	var corridor := event_run("corridor", "easy")
	check.call(send(corridor, "event", "detour") and corridor.room == 2 and corridor.cards.size() == 14
		and corridor.modifiers.is_empty(), "Безпечний обхід Коридору")
	for level in ContentCheck.PROFILES:
		corridor = event_run("corridor", level, level != "easy")
		if level == "easy":
			send(corridor, "event", "shortcut")
		corridor.finish_roll(corridor.roll_id)
		check.call(corridor.room == 1 and corridor.battle.enemy.id == corridor.reserve_enemy
			and corridor.hero.energy == 4 and corridor.cards.count("corruption") == 1, "Резервний бій у Коридорі · " + level)
	var stream := event_run("dim_stream", "hardcore", true)
	check.call(stream.hero.hp == 32 and stream.cards.count("corruption") == 1, "Струмок додає Скверну за повного HP")
	var seals := event_run("broken_seals")
	send(seals, "event", "touch")
	check.call(seals.battle.attack_modifier == 2 and seals.cards.count("corruption") == 2, "Печаті діють на наступний бій")
	seals = event_run("broken_seals", "easy")
	check.call("leave" in seals.event_choice_ids() and send(seals, "event", "ignore")
		and seals.battle.attack_modifier == -1, "Печаті: безпечний вихід і від’ємний модифікатор")

func check_rewards() -> void:
	var diary := event_run("forgotten_diary", "hardcore", true)
	var proposal := diary.reward_ids.duplicate()
	check.call(diary.phase == P.REWARD and diary.cards.count("corruption") == 2 and proposal.size() == 3
		and proposal[0] != proposal[1] and proposal[0] != proposal[2] and proposal[1] != proposal[2], "Щоденник: спершу Скверна, потім три різні позиції")
	diary.reward_ids.assign(["purified_vow","rest","purification_scroll"])
	var old_proposal := diary.reward_ids.duplicate()
	var old_cards := diary.cards.duplicate()
	var rng_state := diary.rng.state
	send(diary, "reward", "purified_vow")
	var target_version := diary.revision
	send(diary, "back")
	check.call(diary.phase == P.REWARD and diary.reward_ids == old_proposal and diary.cards == old_cards
		and diary.rng.state == rng_state and diary.hero.hp == 32, "Назад повертає той самий вибір Щоденника")
	send(diary, "reward", "purified_vow")
	check.call(not diary.command("target", [0], target_version) and diary.hero.hp == 32
		and send(diary, "target", [0]) and diary.hero.hp == 29, "Застаріла ціль відхиляється, нова оплачується")
	for hp in [4, 5]:
		var ritual := event_run("forgotten_diary", "easy", true, hp, 1)
		ritual.reward_ids.assign(["forbidden_ritual"])
		var accepted := send(ritual, "reward", "forbidden_ritual")
		check.call(accepted == (hp == 5), "Поріг Ритуалу · %d HP" % hp)
		if accepted:
			check.call(ritual.phase == P.ROLL_INTENT and ritual.hero.hp == 1 and ritual.cards.count("corruption") == 0,
				"За двох карт Ритуал очищує автоматично й бере ціну один раз")
	for id in ["rest", "bitter_potion"]:
		var potion := DungeonRun.new()
		potion.start(3)
		potion.route[1] = {"kind":"battle","id":FOE}
		potion.phase = P.REWARD
		potion.reward_ids.assign([id])
		check.call(send(potion, "reward", id) and potion.hero.hp == 32 and potion.room == 1
			and potion.cards.count("corruption") == int(id == "bitter_potion"), "Зілля при 32 HP · " + id)
	for count in 4:
		var sample := DungeonRun.new()
		sample.start(9)
		sample.route[1] = {"kind":"battle","id":FOE}
		sample.rules = sample.rules.duplicate()
		sample.rules.rewards = ["rest","blade","endurance_mark"].slice(0, count)
		sample.open_rewards("battle")
		check.call(sample.reward_ids.size() == count and sample.room == (0 if count else 1)
			and (count > 0 or sample.notices == [{"kind": "no_rewards"}]), "Розмір пропозиції · %d" % count)
	var chained := DungeonRun.new()
	chained.start(9)
	chained.rules = chained.rules.duplicate()
	chained.rules.rewards = []
	chained.route[1] = {"kind":"event","id":"oath_hall","risky":true}
	chained.route[2] = {"kind":"battle","id":FOE}
	chained.open_rewards("battle")
	check.call(chained.room == 2 and chained.notices.size() == 2 and chained.notices[0].kind == "no_rewards"
		and chained.notices[1].event_id == "oath_hall", "Порожня пропозиція та обов’язкова подія зберігають повідомлення")
	var gear := DungeonRun.new()
	gear.start(10)
	gear.phase = P.REWARD
	gear.reward_ids.assign(["endurance_mark"])
	check.call(send(gear, "reward", "endurance_mark") and not gear.reward_available("endurance_mark")
		and "endurance_mark" not in gear.cards and gear.equipment == ["endurance_mark"], "Екіпіровка окремо від колоди та без дублювання")

func check_corruption_confirmation() -> void:
	var temple := event_run("temple")
	var deck := temple.cards.duplicate()
	var random_state := temple.rng.state
	check.call(send(temple, "event", "pray") and temple.phase == P.TARGET
		and RunChoices.corruption_targets(temple.cards, temple.selection_effects).is_empty()
		and temple.hero.hp == 32 and temple.cards == deck, "Храм запитує згоду при нулі Скверни")
	var old_version := temple.revision
	check.call(send(temple, "back") and temple.phase == P.EVENT and temple.hero.hp == 32
		and temple.cards == deck and temple.rng.state == random_state, "Відмова від нульового очищення зберігає стан")
	check.call(send(temple, "event", "pray") and not temple.command("confirm_corruption", null, old_version)
		and not send(temple, "target", [0]) and temple.hero.hp == 32, "Застаріла згода й вибір індексу відхиляються")
	check.call(send(temple, "confirm_corruption") and not send(temple, "confirm_corruption")
		and temple.cards == deck and temple.hero.hp == 29 and temple.room == 2, "Згода на нуль застосовує оголошену ціну один раз")

	var ritual := event_run("forgotten_diary", "easy", true, 5)
	ritual.reward_ids.assign(["forbidden_ritual", "rest"])
	var proposal := ritual.reward_ids.duplicate()
	check.call(send(ritual, "reward", "forbidden_ritual") and ritual.phase == P.TARGET
		and ritual.cards.count("corruption") == 1 and ritual.hero.hp == 5, "Ритуал показує підтвердження часткового очищення")
	check.call(send(ritual, "back") and ritual.reward_ids == proposal and ritual.hero.hp == 5
		and ritual.cards.count("corruption") == 1, "Повернення з Ритуалу зберігає пропозицію й колоду")
	check.call(send(ritual, "reward", "forbidden_ritual") and send(ritual, "confirm_corruption")
		and ritual.hero.hp == 1 and ritual.cards.size() == 14, "Ритуал після згоди прибирає одну доступну Скверну")

	var scroll := event_run("forgotten_diary", "easy", true)
	scroll.cards.assign(["corruption"])
	scroll.reward_ids.assign(["purification_scroll"])
	check.call(send(scroll, "reward", "purification_scroll") and scroll.phase == P.TARGET
		and send(scroll, "confirm_corruption") and scroll.cards == ["corruption"], "Підтвердження не видаляє останню карту колоди")

func check_escape() -> void:
	for level in ContentCheck.PROFILES:
		var run := DungeonRun.new()
		run.start(5, level)
		run.route[1] = {"kind":"battle","id":FOE}
		run.encounter("enemy_forgotten_slave")
		run.finish_roll(run.roll_id)
		send(run, "keep", [])
		run.battle.deck.hand.assign(["strike"])
		send(run, "card", 0)
		var energy := run.hero.energy
		var intent := run.battle.intent.duplicate(true)
		var cost := int(run.profile.escape_corruption) + 1
		check.call(send(run, "escape") and run.escape_price() == cost and send(run, "cancel")
			and run.battle.prepared == ["strike"] and run.hero.energy == energy and run.battle.intent == intent,
			"Скасування втечі зберігає ряд, енергію та намір · " + level)
		send(run, "escape")
		var previous := run.battle
		check.call(send(run, "flee") and run.cards.count("corruption") == cost and run.room == 1
			and previous.turn_history.is_empty() and run.reward_ids.is_empty(), "Втеча від Раба без відповіді й нагороди · " + level)
	run_boss_escape()

func run_boss_escape() -> void:
	var run := DungeonRun.new()
	run.start(5)
	run.room = 7
	run.encounter("enemy_bone_priest")
	run.finish_roll(run.roll_id)
	send(run, "keep", [])
	check.call(not send(run, "escape") and run.phase == P.PLAY, "Втеча від Вартового недоступна")
