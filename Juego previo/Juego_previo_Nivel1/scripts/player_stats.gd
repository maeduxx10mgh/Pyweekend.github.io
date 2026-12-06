## Vida del jugador en el combate animado. Es estática: no va en ninguna escena.
class_name PlayerStats
extends RefCounted

const DEFAULT_MAX_HP := 30

static var max_hp: int = DEFAULT_MAX_HP
static var hp: int = DEFAULT_MAX_HP


## Vida llena. Si new_max <= 0 se queda el máximo que había.
static func reset(new_max: int = 0) -> void:
	if new_max > 0:
		max_hp = new_max
	hp = max_hp


static func is_dead() -> bool:
	return hp <= 0
