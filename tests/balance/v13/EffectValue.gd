extends RefCounted

const Status := preload("res://game/battle/BattleStatuses.gd")
# Орієнтири одного майбутнього обміну для оцінювання без читання прихованого наміру.
const EXPECTED_HERO_ATTACK := 10.0
const EXPECTED_ENEMY_ATTACK := 9.0
const EXPECTED_BLOCK := 6.0
const DISCOUNT := 0.65

static func future(view: Dictionary, forecast: Dictionary, weights: Dictionary) -> float:
	var hp_left := maxi(1, int(view.enemy_hp) - int(forecast.damage))
	var horizon := clampf(float(hp_left + int(forecast.next_enemy_block)) / EXPECTED_HERO_ATTACK, 0.35, 2.5)
	var damage := float(weights.damage)
	var health := float(weights.health)
	var tuning: Dictionary = view.get("status_tuning", {})
	var rot_damage := Status.parameter(tuning, Status.FLESH_ROT, "tick_damage", Status.PERIODIC_DAMAGE)
	var cut_damage := Status.parameter(tuning, Status.LACERATION, "tick_damage", Status.PERIODIC_DAMAGE)
	var broken_percent := Status.parameter(tuning, Status.BROKEN_STANCE, "block_percent", Status.BLOCK_PERCENT)
	var rot_pressure := rot_damage * minf(horizon, remaining(forecast.statuses, Status.FLESH_ROT))
	var laceration := cut_damage * minf(horizon, remaining(forecast.statuses, Status.LACERATION))
	var injured := 0.20 * EXPECTED_ENEMY_ATTACK * minf(horizon, remaining(forecast.statuses, Status.INJURY))
	var weakened := 0.25 * EXPECTED_BLOCK * minf(horizon, remaining(forecast.statuses, Status.BONE_WEAKNESS))
	var decayed := 0.20 * EXPECTED_HERO_ATTACK * minf(horizon, remaining(forecast.statuses, Status.MUSCLE_DECAY))
	var breached := 0.25 * EXPECTED_HERO_ATTACK * minf(horizon, remaining(forecast.statuses, Status.BREACHED_DEFENSE))
	var broken := float(100 - broken_percent) / 100.0 * EXPECTED_BLOCK * minf(horizon, remaining(forecast.statuses, Status.BROKEN_STANCE))
	var prepared := float(forecast.preparation.get("damage", 0))
	if forecast.preparation.has("status"):
		prepared += rot_damage * maxf(0.0, horizon - 0.5)
	return DISCOUNT * ((laceration + breached + broken - decayed) * damage
		+ (injured - weakened - rot_pressure - minf(1.0, horizon) * prepared) * health)

static func remaining(snapshot: Dictionary, id: String) -> float:
	return float(maxi(int(snapshot.active.get(id, 0)), int(snapshot.pending.get(id, 0))))

static func hand(effects: Dictionary, view: Dictionary, weights: Dictionary) -> float:
	if effects.has("disruption"):
		if view.get("preparation_possible", true):
			return minf(1.0, 0.3 + float(view.get("preparation", {}).get("damage", 0)) * 0.2) * weights.health
		return 0.0
	var status: String = effects.get("status", "")
	var can_hit := int(effects.get("damage", 0)) > int(view.get("enemy_block", 0))
	match status:
		Status.INJURY:
			return 0.55 * weights.health * float(can_hit)
		Status.BROKEN_STANCE:
			return 0.42 * weights.damage
		Status.BREACHED_DEFENSE, Status.LACERATION:
			return 0.65 * weights.damage * float(can_hit)
	return 0.0
