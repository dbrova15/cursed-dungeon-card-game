extends Resource
class_name PlayerState

# =========================
# === Core Characteristics
# =========================

var hp: int
var hp_max: int

var energy: int
var energy_max: int

var block: int
var corruption: int

# =========================
# === Phase / Lifecycle
# =========================

enum Phase {
	EXPLORE,
	BATTLE,
	DEAD
}

var phase: Phase = Phase.EXPLORE

# =========================
# === Status System (MVP)
# =========================

# Example:
# { "weak": 1, "regen": 2, "next_turn_energy_bonus": 1 }
var statuses: Dictionary = {}

# Flags for runtime logic (battle scoped)
var battle_flags: Dictionary = {}

# Flags for whole run
var run_flags: Dictionary = {}

# =========================
# === Lifecycle Methods
# =========================

func reset_for_battle() -> void:
	block = 0
	battle_flags.clear()
	phase = Phase.BATTLE

func start_turn() -> void:
	energy = energy_max

func end_turn() -> void:
	energy = 0

func die() -> void:
	hp = 0
	phase = Phase.DEAD

# =========================
# === Resource Handling
# =========================

func can_pay_energy(cost: int) -> bool:
	return cost >= 0 and energy >= cost

func spend_energy(cost: int) -> void:
	if can_pay_energy(cost):
		energy -= cost

func gain_energy(amount: int) -> void:
	energy += maxi(0, amount)

# =========================
# === Combat Methods
# =========================

func add_block(amount: int) -> void:
	block += maxi(0, amount)

func take_damage(amount: int) -> int:
	var absorbed := mini(block, maxi(0, amount))
	block -= absorbed
	var lost := clampi(amount - absorbed, 0, hp)
	hp -= lost
	if hp == 0:
		die()
	return lost

func heal(amount: int) -> void:
	hp = mini(hp_max, hp + maxi(0, amount))

# =========================
# === Corruption
# =========================

func add_corruption(amount: int) -> void:
	corruption += maxi(0, amount)

func cleanse_corruption(amount: int) -> void:
	corruption = maxi(0, corruption - maxi(0, amount))

# =========================
# === Status API
# =========================

func add_status(name: String, value: int = 1) -> void:
	statuses[name] = get_status(name) + value

func get_status(name: String, default: int = 0) -> int:
	return statuses.get(name, default)

func remove_status(name: String) -> void:
	statuses.erase(name)

func has_status(name: String) -> bool:
	return statuses.has(name)

# =========================
# === Flags API
# =========================

func set_battle_flag(key: String, value) -> void:
	battle_flags[key] = value

func get_battle_flag(key: String, default_value = null):
	return battle_flags.get(key, default_value)

func clear_battle_flags() -> void:
	battle_flags.clear()

func set_run_flag(key: String, value) -> void:
	run_flags[key] = value

func get_run_flag(key: String, default_value = null):
	return run_flags.get(key, default_value)
