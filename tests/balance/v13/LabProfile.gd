extends RefCounted

const Base := preload("res://tests/balance/v12/LabProfile.gd")
const CONFIG := "res://tests/balance/v13/profiles.json"
const PREFIX := "V13-"
const CONTROLS := ["B0", "B1"]
const SINGLE_ENEMY := ["N1a", "N1b", "N2", "N3", "N4", "N5"]
const ENEMY_SET := ["N1a", "N2", "N3", "N4", "N5"]
const HERO_SET := ["H1", "H2", "H3", "H4", "H5"]

var base := Base.new()

func activate(id: String) -> Dictionary:
	var profile := id.trim_prefix(PREFIX)
	if id == profile or profile not in CONTROLS + SINGLE_ENEMY + HERO_SET + ["N", "F"]:
		return {"error": "Невідомий профіль v13.0 · " + id}
	var data := candidate(profile)
	if data.has("error"):
		return data
	return base.install(id, data.pack, data.level, 5, data.expected, data.overlay_sha256, true)

func candidate(profile: String) -> Dictionary:
	var parameters: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	var inherited: Variant = JSON.parse_string(FileAccess.get_file_as_string(Base.CONFIG))
	if not parameters is Dictionary or not inherited is Dictionary:
		return {"error": "Некоректні таблиці лабораторії."}
	var pack := base.base_pack.duplicate(true)
	var level := base.base_level.duplicate(true)
	var problem := base.expand_enemies(pack, inherited.actions)
	if not problem.is_empty():
		return {"error": problem}
	if profile != "B0":
		pack.cards.step_back.effects.block = inherited.step_back_block
		for candidate in ["E3a", "E3b"]:
			base.add_reward_card(pack, level, inherited.candidates[candidate])
	for change: String in enemy_changes(profile):
		for enemy: String in parameters.enemy_changes[change]:
			var actions: Array = pack.enemies[enemy].actions
			for slot: String in parameters.enemy_changes[change][enemy]:
				var patch: Dictionary = parameters.enemy_changes[change][enemy][slot]
				if change == "N5":
					actions[int(slot)].erase("energy_loss_on_hit")
					actions[int(slot)].merge(patch, true)
				else:
					actions[int(slot)] = patch
	var candidates := HERO_SET if profile == "F" else [profile] if profile in HERO_SET else []
	for candidate: String in candidates:
		base.add_reward_card(pack, level, parameters.hero_cards[candidate])
	var expected := 14 if profile == "B0" else 16 + candidates.size()
	var overlay_hash := (FileAccess.get_sha256(Base.CONFIG) + FileAccess.get_sha256(CONFIG)).sha256_text()
	return {"pack": pack, "level": level, "expected": expected, "overlay_sha256": overlay_hash}

func enemy_changes(profile: String) -> Array:
	if profile in SINGLE_ENEMY:
		return [profile]
	if profile == "F" or profile == "N" or profile in HERO_SET:
		return ENEMY_SET
	return []
