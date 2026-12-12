extends RefCounted

const CONFIG := "res://tests/balance/v12/profiles.json"
const LEVEL := "cursed_dungeon"
const IDS := ["E0", "E1", "E2", "E3a", "E3b", "E3c"]
const HEROES_FILE := "res://game/data/archetypes/player_archetypes.json"

var base_pack := {"cards": Registry.cards_by_id, "enemies": Registry.enemies_by_id,
	"events": Registry.events_by_id, "oaths": Registry.oaths_by_id, "rewards": Registry.rewards_by_id}
var base_level := Registry.get_dungeon(LEVEL)

func activate(id: String) -> Dictionary:
	if id not in IDS:
		return {"error": "Невідомий лабораторний профіль " + id}
	var parameters: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not parameters is Dictionary:
		return {"error": "Некоректний JSON профілів v12.0."}
	var pack := base_pack.duplicate(true)
	var level := base_level.duplicate(true)
	if id != "E0":
		var actions: Variant = parameters.get("actions")
		if not actions is Dictionary:
			return {"error": "Некоректна таблиця D/E."}
		var problem := expand_enemies(pack, actions)
		if not problem.is_empty():
			return {"error": problem}
	if id == "E2":
		pack.cards.step_back.effects.block = parameters.get("step_back_block")
	if id.begins_with("E3"):
		var model: Variant = parameters.get("candidates", {}).get(id)
		if not model is Dictionary or not model.has_all(["id", "name"]) or pack.cards.has(model.id) or pack.rewards.has(model.id):
			return {"error": "Некоректна або дубльована карта " + id}
		add_reward_card(pack, level, model)
	return install(id, pack, level, 3 if id == "E0" else 5, 15 if id.begins_with("E3") else 14,
		FileAccess.get_sha256(CONFIG))

func add_reward_card(pack: Dictionary, level: Dictionary, model: Dictionary) -> void:
	pack.cards[model.id] = model
	pack.rewards[model.id] = {"id": model.id, "name": model.name, "tier": "CORE",
		"type": "active", "effects": {"card": model.id}}
	level.rewards.append(model.id)

func install(id: String, pack: Dictionary, level: Dictionary, action_count: int, reward_count: int,
		overlay_sha256: String, v13 := false) -> Dictionary:
	var heroes: Variant = JSON.parse_string(FileAccess.get_file_as_string(HEROES_FILE))
	if not heroes is Dictionary:
		return {"error": "Некоректний JSON архетипів."}
	var problem := ContentCheck.validate(pack, heroes, level, Registry.difficulty_profiles,
		action_count, reward_count, v13)
	if not problem.is_empty():
		return {"error": problem}
	Registry.cards_by_id = pack.cards
	Registry.enemies_by_id = pack.enemies
	Registry.rewards_by_id = pack.rewards
	Registry.dungeons_by_id[LEVEL] = level
	var effective := {"cards": pack.cards, "enemies": pack.enemies, "rewards": pack.rewards, "level": level}
	return {"id": id, "overlay_sha256": overlay_sha256,
		"effective_sha256": JSON.stringify(effective, "", true).sha256_text(),
		"reward_count": level.rewards.size(), "action_count": action_count}

func expand_enemies(pack: Dictionary, actions: Dictionary) -> String:
	if actions.size() != pack.enemies.size():
		return "Лабораторний пакет повинен містити D/E кожного ворога."
	for id: String in pack.enemies:
		var extra: Variant = actions.get(id)
		if not extra is Array or extra.size() != 2:
			return "%s · Очікуються рівно дві дії D/E." % id
		pack.enemies[id].actions.append_array(extra)
	return ""
