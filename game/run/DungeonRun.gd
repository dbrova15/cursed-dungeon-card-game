class_name DungeonRun
extends RefCounted

enum Phase { START, ROLL_ROOM, ROLL_INTENT, MULLIGAN, PLAY, ESCAPE, REWARD, CORRIDOR, TEMPLE, WON, LOST }

var phase := Phase.START
var hero: PlayerState
var cards: Array[String] = []
var battle: DungeonBattle
var room := -1
var rules: Dictionary
var oath: Dictionary
var rng := RandomNumberGenerator.new()
var room_face := 0
var face := 1
var roll_id := 0
var revision := 0
var modifier := 0

func start(run_seed: int) -> void:
	rng.seed = run_seed
	var created := PlayerFactory.create_from_archetype(Registry,"oathbearer")
	hero = created.player
	cards = DeckFactory.create_starting_deck(Registry,created.starting_deck,false).draw_pile
	oath = Registry.get_oath(created.starting_oath_id)
	rules = Registry.get_dungeon("cursed_dungeon")
	room = -1
	modifier = 0
	next_room()

func next_room() -> void:
	room_face = 0
	room += 1
	battle = null
	hero.phase = PlayerState.Phase.EXPLORE
	match room:
		1: roll(Phase.ROLL_ROOM)
		3: phase = Phase.TEMPLE
		_: encounter(rules.encounters[room])

func encounter(id: String) -> void:
	battle = DungeonBattle.new(hero,cards,Registry.get_enemy(id),rng,rules,oath.carry,modifier)
	modifier = 0
	roll(Phase.ROLL_INTENT)

func roll(target: Phase) -> void:
	phase = target
	roll_id += 1
	face = rng.randi_range(1,6)

func finish_roll(token: int) -> void:
	if token != roll_id:
		return
	if phase == Phase.ROLL_ROOM:
		room_face = face
		if face <= rules.split:
			encounter(rules.encounters[room])
		else:
			phase = Phase.CORRIDOR
	elif phase == Phase.ROLL_INTENT:
		battle.begin_turn((face - 1) >> 1)
		phase = Phase.MULLIGAN if battle.round_number == 1 else Phase.PLAY

func command(action: String, arg: Variant, version: int) -> void:
	if version != revision:
		return
	var previous_phase := phase
	var played := false
	match phase:
		Phase.MULLIGAN:
			if action == "keep" and arg is Array and battle.mulligan(arg):
				phase = Phase.PLAY
		Phase.PLAY:
			match action:
				"card":
					played = arg is int and battle.prepare(arg)
				"undo":
					played = arg is int and battle.undo(arg)
				"end":
					battle.end_turn()
					if hero.hp == 0:
						phase = Phase.LOST
					elif battle.hp == 0:
						phase = Phase.WON if room == 4 else Phase.REWARD
					else:
						roll(Phase.ROLL_INTENT)
				"escape":
					if room != 4:
						phase = Phase.ESCAPE
		Phase.ESCAPE:
			if action == "cancel":
				phase = Phase.PLAY
			elif action == "flee":
				for i in int(rules.escape_cost):
					cards.append("corruption")
				next_room()
		Phase.REWARD:
			if action == "reward" and arg in rules.rewards:
				var prize := Registry.get_reward(arg)
				if prize.has("card"):
					cards.append(prize.card)
				else:
					hero.heal(prize.heal)
				next_room()
		Phase.CORRIDOR:
			var event := Registry.get_event("corridor")
			if action == "shortcut":
				for i in int(event.corruption):
					cards.append("corruption")
				modifier = event.bonus
				encounter(event.enemy)
			elif action == "detour":
				modifier = event.penalty
				next_room()
		Phase.TEMPLE:
			var price := int(Registry.get_event("temple").price)
			if action == "cleanse" and hero.hp > price and "corruption" in cards:
				hero.hp -= price
				cards.erase("corruption")
				next_room()
			elif action == "leave":
				next_room()
	if played or previous_phase != phase:
		revision += 1
