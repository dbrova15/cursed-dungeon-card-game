class_name RouteGenerator
extends RefCounted

static func generate(rules: Dictionary, profile: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var templates: Array = rules.room_templates
	var template: String = templates[rng.randi_range(0, templates.size() - 1)]
	var enemies := sample(rules.enemies, rules.enemies.size(), rng)
	var events := sample(rules.events, 3, rng)
	var slots := event_slots(template)
	var corridor := events.find("corridor")
	if corridor >= 0:
		events.remove_at(corridor)
		var allowed := corridor_slots(template)
		var position: int = allowed[rng.randi_range(0, allowed.size() - 1)]
		events.insert(slots.find(position), "corridor")

	var risky: Array = []
	var remaining := events.duplicate()
	var quota := int(profile.risky_event_count)
	if corridor >= 0 and quota > 0:
		risky.append("corridor")
		remaining.erase("corridor")
	risky.append_array(sample(remaining, quota - risky.size(), rng))

	var rooms: Array[Dictionary] = []
	var enemy_index := 0
	var event_index := 0
	for kind in template:
		match kind:
			"B":
				rooms.append({"kind":"battle", "id":enemies[enemy_index]})
				enemy_index += 1
			"E":
				var id: String = events[event_index]
				rooms.append({"kind":"event", "id":id, "risky":id in risky})
				event_index += 1
			"F":
				rooms.append({"kind":"boss", "id":rules.boss})
	return {"rooms":rooms, "reserve":enemies.back()}

static func sample(pool: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var shuffled := pool.duplicate()
	for index in mini(count, pool.size()):
		var other := rng.randi_range(index, pool.size() - 1)
		var item: Variant = shuffled[index]
		shuffled[index] = shuffled[other]
		shuffled[other] = item
	return shuffled.slice(0, count)

static func event_slots(template: String) -> Array[int]:
	var slots: Array[int] = []
	for index in template.length():
		if template[index] == "E":
			slots.append(index)
	return slots

static func corridor_slots(template: String) -> Array[int]:
	var slots: Array[int] = []
	for index in event_slots(template):
		var with_battle := template.left(index) + "B" + template.substr(index + 1)
		if longest_battle_streak(with_battle) <= 3:
			slots.append(index)
	return slots

static func longest_battle_streak(template: String) -> int:
	var streak := 0
	var longest := 0
	for kind in template:
		streak = 0 if kind == "E" else streak + 1
		longest = maxi(longest, streak)
	return longest
