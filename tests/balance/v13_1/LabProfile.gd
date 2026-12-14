extends RefCounted

const Prior := preload("res://tests/balance/v13/LabProfile.gd")
const Positions := preload("res://game/run/RewardPositions.gd")
const CONFIG := "res://tests/balance/v13_1/profiles.json"
const PREFIX := "V13.1-"
const EXPERIMENTS := ["E1", "E2", "E3", "E4", "E5", "E6", "E7", "E8"]

var v13 := Prior.new()

func activate(id: String) -> Dictionary:
	var name := id.trim_prefix(PREFIX)
	if id == name or name not in EXPERIMENTS + ["B0", "F"]:
		return {"error": "Невідомий профіль v13.1 · " + id}
	var config: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not config is Dictionary or not config.has_all(EXPERIMENTS):
		return {"error": "Некоректна таблиця профілів v13.1."}
	var baseline := v13.candidate("F")
	if baseline.has("error"):
		return baseline
	var pack: Dictionary = baseline.pack
	var level: Dictionary = baseline.level
	var changes := EXPERIMENTS if name == "F" else [name] if name in EXPERIMENTS else []
	for experiment: String in changes:
		var problem := edit(pack, level, config[experiment])
		if not problem.is_empty():
			return {"error": experiment + " · " + problem}
	var overlay_hash := (str(baseline.overlay_sha256) + FileAccess.get_sha256(CONFIG)).sha256_text()
	var profile := v13.base.install(id, pack, level, 5, 21, overlay_hash, true)
	if profile.has("error"):
		return profile
	profile.changes = changes
	profile.reward_positions = level.get("reward_positions", level.rewards).size()
	profile.status_tuning = level.get("status_tuning", {})
	profile.profile_parameters = {}
	for experiment: String in changes:
		profile.profile_parameters[experiment] = config[experiment]
	return profile

func edit(pack: Dictionary, level: Dictionary, patch: Dictionary) -> String:
	if patch.has("card"):
		var card: Dictionary = pack.cards.get(patch.card.id, {})
		if card.is_empty():
			return "Немає карти"
		card.effects.merge(patch.card.effects, true)
	if patch.has("enemy"):
		var enemy: Dictionary = pack.enemies.get(patch.enemy.id, {})
		var slot := int(patch.enemy.slot)
		if enemy.is_empty() or slot < 0 or slot >= enemy.actions.size():
			return "Немає дії ворога"
		enemy.actions[slot].merge(patch.enemy.fields, true)
	if patch.has("status"):
		for status: String in patch.status:
			var values: Dictionary = patch.status[status]
			if not valid_status_values(status, values):
				return "Некоректні параметри стану " + status
			if not level.has("status_tuning"):
				level.status_tuning = {}
			level.status_tuning[status] = values
	if patch.has("double_positions"):
		var non_combat: Array = level.rewards.filter(func(id: String) -> bool: return pack.rewards[id].type != "active")
		if non_combat.size() != 7 or patch.double_positions.size() != 7 or not non_combat.all(
				func(id: String) -> bool: return id in patch.double_positions):
			return "Подвоюються рівно сім наявних небойових видів"
		level.reward_positions = Positions.build(level.rewards, patch.double_positions)
	return ""

func valid_status_values(id: String, values: Dictionary) -> bool:
	if id in DungeonBattle.Statuses.PERIODIC:
		return values.size() == 2 and ContentCheck.number(values.get("duration"), 1) and ContentCheck.number(values.get("tick_damage"), 1)
	return id == DungeonBattle.Statuses.BROKEN_STANCE and values.size() == 1 and ContentCheck.number(values.get("block_percent")) 		and int(values.block_percent) <= 100
