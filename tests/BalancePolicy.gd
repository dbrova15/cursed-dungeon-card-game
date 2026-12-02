extends RefCounted

const P := DungeonRun.Phase
const EVENT_PREFERENCES := {
	"oath_hall":["accept","decline"],
	"bone_altar":["leave","sacrifice","pass_altar"],
	"forgotten_diary":["read","leave"],
	"broken_seals":["touch","leave","ignore"],
	"temple":["pray","leave"],
	"corridor":["detour","shortcut"],
	"dim_stream":["drink","detour"],
}
const REWARD_PREFERENCE := ["endurance_mark", "rest", "bitter_potion", "empowered_defend", "blade",
	"oath_strike", "restrained_step", "dark_resolve", "forbidden_technique", "purification_scroll",
	"step_back", "forbidden_ritual", "purified_vow", "hollow_gaze"]
var health_probe := PlayerState.new()

func select(battle: DungeonBattle, strategy: String, rng: RandomNumberGenerator) -> Array[int]:
	var options: Array[int] = []
	for i in battle.deck.hand.size():
		if battle.deck.hand[i] != "corruption":
			options.append(i)
	if strategy == "tactical":
		return search(battle, [], options, battle.player.energy).cards
	var picked: Array[int] = []
	var energy := battle.player.energy
	for index: int in RouteGenerator.sample(options, options.size(), rng):
		var cost := int(Registry.get_card(battle.deck.hand[index]).cost)
		if cost <= energy:
			energy -= cost
			picked.append(index)
	return picked

func search(battle: DungeonBattle, chosen: Array[int], options: Array[int], energy: int) -> Dictionary:
	var best := {"score":score(battle, chosen, energy), "cards":chosen}
	var considered := {}
	for index in options:
		var id := battle.deck.hand[index]
		if considered.has(id):
			continue
		var cost := int(Registry.get_card(id).cost)
		if cost > energy:
			continue
		considered[id] = true
		var remaining := options.duplicate()
		remaining.erase(index)
		var order := chosen.duplicate()
		order.append(index)
		var candidate := search(battle, order, remaining, energy - cost)
		if candidate.score > best.score:
			best = candidate
	return best

func score(battle: DungeonBattle, chosen: Array[int], energy: int) -> float:
	var offense := 0
	var defense := battle.player.block
	var foe_block := battle.block
	var hp := battle.hp
	var bonus := 0
	var seal_intact := battle.seal
	var broke_seal := false
	var attacked := false
	var reserve := 0
	var draws := 0
	var conditional_draws := 0
	var added_corruption := 0
	for index in chosen:
		var effects := Registry.get_card(battle.deck.hand[index]).effects as Dictionary
		if effects.has("damage"):
			var hit := battle.attack_damage(effects, bonus, foe_block, defense)
			var lost := mini(hp, maxi(0, hit - foe_block))
			foe_block = maxi(0, foe_block - hit)
			if not broke_seal:
				hp -= lost
				offense += lost
				if hp == 0 and seal_intact:
					hp = 1
					seal_intact = false
					broke_seal = true
			bonus = 0
			attacked = true
		defense += int(effects.get("block", 0))
		bonus += int(effects.get("empower", 0))
		reserve = maxi(reserve, effects.get("reserve", 0))
		draws += int(effects.get("next_draw", 0))
		conditional_draws += int(effects.get("draw_without_attacks", 0))
		added_corruption += int(effects.get("corruption", 0))
	health_probe.hp = battle.player.hp
	health_probe.block = defense
	var response := EnemyIntent.strike(battle.intent, health_probe)
	var value := float(offense) - float(response.lost) * 2.4 - added_corruption * 1.1
	if health_probe.hp == 0:
		return value - 500
	if hp == 0:
		return value + 12
	if broke_seal:
		value += 7
	if energy > 0:
		value += mini(battle.carry, health_probe.block) * 0.7
	if not attacked:
		value += reserve * 1.5
		draws += conditional_draws
	if response.lost > 0:
		value -= int(battle.intent.get("energy_loss_on_hit", 0)) * 3.0
		value -= int(battle.intent.get("corruption_on_hit", 0))
	return value + mini(draws, battle.draw_limit) * 1.3

func event_choice(run: DungeonRun) -> String:
	var event := Registry.get_event(run.current_room().id)
	var preferred: Array = EVENT_PREFERENCES[event.id].duplicate()
	if event.id == "dim_stream" and run.hero.hp > 28:
		preferred.reverse()
	for id: String in preferred:
		var effects: Dictionary = event.choices[id].effects
		if (id in run.event_choice_ids() and useful_choice(run, effects)
				and RunChoices.unavailable(effects, run.hero, run.cards, run.profile).is_empty()):
			return id
	return ""

func reward_choice(run: DungeonRun) -> String:
	var preferred := REWARD_PREFERENCE.duplicate()
	if run.hero.hp > 26:
		preferred.erase("rest")
		preferred.erase("bitter_potion")
		preferred.insert(6, "rest")
		preferred.insert(10, "bitter_potion")
	for id: String in preferred:
		if id in run.reward_ids and useful_choice(run, Registry.get_reward(id).effects):
			return id
	return run.reward_ids[0] if not run.reward_ids.is_empty() else ""

func useful_choice(run: DungeonRun, effects: Dictionary) -> bool:
	return (effects.get("remove") != RunChoices.CORRUPTION
		or not RunChoices.corruption_targets(run.cards, effects).is_empty())

func target_choice(run: DungeonRun) -> Array:
	var candidates := RunChoices.candidates(run.cards, run.selection_effects)
	if run.selection_effects.remove == "any" and "corruption" in run.cards:
		return [run.cards.find("corruption")]
	return candidates.slice(0, mini(int(run.selection_effects.remove_max), run.cards.size() - 1))

func replacements(run: DungeonRun) -> Array[int]:
	var chosen: Array[int] = []
	var battle := run.battle
	var supply := battle.deck.draw_pile.size() + battle.deck.discard_pile.size()
	for index in battle.deck.hand.size():
		if battle.deck.hand[index] != "corruption" or chosen.size() >= mini(battle.mulligan_limit, supply):
			continue
		var price := (chosen.size() + 1) * battle.mulligan_hp_cost
		if run.hero.hp - price >= 18:
			chosen.append(index)
	return chosen
