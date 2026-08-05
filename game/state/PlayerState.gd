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
	pass

func start_turn() -> void:
	pass

func end_turn() -> void:
	pass

func die() -> void:
	pass

# =========================
# === Resource Handling
# =========================

func can_pay_energy(cost: int) -> bool:
	return false

func spend_energy(cost: int) -> void:
	pass

func gain_energy(amount: int) -> void:
	pass

# =========================
# === Combat Methods
# =========================

func add_block(amount: int) -> void:
	pass

func take_damage(amount: int) -> int:
	return 0

func heal(amount: int) -> void:
	pass

# =========================
# === Corruption
# =========================

func add_corruption(amount: int) -> void:
	pass

func cleanse_corruption(amount: int) -> void:
	pass

# =========================
# === Status API
# =========================

func add_status(name: String, value: int = 1) -> void:
	pass

func get_status(name: String, default: int = 0) -> int:
	return default

func remove_status(name: String) -> void:
	pass

func has_status(name: String) -> bool:
	return false

# =========================
# === Flags API
# =========================

func set_battle_flag(key: String, value) -> void:
	pass

func get_battle_flag(key: String, default_value = null):
	return default_value

func clear_battle_flags() -> void:
	pass

func set_run_flag(key: String, value) -> void:
	pass

func get_run_flag(key: String, default_value = null):
	return default_value
