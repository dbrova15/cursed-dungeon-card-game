extends Resource

## Коефіцієнти для локальної сцени, незалежні від налаштувань гри.
@export_range(0.0, 1.0, 0.01) var cloth_motion: float = 1.0
@export_range(0.0, 1.0, 0.01) var fire_motion: float = 1.0
@export_range(0.0, 1.0, 0.01) var fog_motion: float = 1.0
@export_range(0.0, 1.0, 0.01) var candle_motion: float = 1.0
@export_range(0.0, 1.0, 0.01) var flicker: float = 1.0
@export_range(0.0, 1.0, 0.01) var particle_ratio: float = 1.0
@export var advances_time: bool = true
