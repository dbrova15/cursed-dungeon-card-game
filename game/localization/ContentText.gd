class_name ContentText
extends RefCounted

const INTENT_SLOTS := ["a", "b", "c", "d", "e"]

static func field(group: String, id: String, field_name: String) -> String:
	return Localization.text("%s.%s.%s" % [group, id, field_name])

static func title(group: String, id: String) -> String:
	return field(group, id, "name")

static func intent(enemy_id: String, slot: int) -> String:
	return field("enemy", enemy_id + ".intent." + INTENT_SLOTS[slot], "name")

static func choice(event_id: String, choice_id: String) -> String:
	return field("event", event_id + ".choice." + choice_id, "name")

static func difficulty(id: String) -> String:
	return Localization.text("settings.difficulty." + id)
