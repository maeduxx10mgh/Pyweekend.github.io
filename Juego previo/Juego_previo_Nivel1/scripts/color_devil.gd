## Diablito de color (Nivel 6): doble daño con el arma correcta.
## Gris/verde: dardo | rojo: agua bendita | azul: dardo de fuego.
## Es un AmbushDevil; con zone_size tapa todo el ancho de la escalera.
class_name ColorDevil
extends AmbushDevil

enum DevilColor { GRIS, ROJO, AZUL, VERDE }

const WEAKNESS := {
	DevilColor.GRIS: Inventory.CERBATANA,
	DevilColor.ROJO: Inventory.AGUA_BENDITA,
	DevilColor.AZUL: Inventory.DARDO_FUEGO,
	DevilColor.VERDE: Inventory.CERBATANA,
}

@export var color: DevilColor = DevilColor.ROJO


func damage_from(weapon_id: String, base_damage: int) -> int:
	return base_damage * 2 if weapon_id == WEAKNESS[color] else base_damage


const COLOR_LABELS := { DevilColor.GRIS: "gris", DevilColor.ROJO: "rojo", DevilColor.AZUL: "azul", DevilColor.VERDE: "verde" }


## Cada color usa el sprite de su diablito (gris = rojo, no hay arte gris).
func combat_data() -> EnemyData:
	catalog_id = _catalog_for_color()
	return super()


## Id del catálogo según el color. BossDevil lo cambia a "jefe".
func _catalog_for_color() -> String:
	return {DevilColor.AZUL: "azul", DevilColor.VERDE: "verde"}.get(color, "rojo")


func _fill_combat_look(data: EnemyData) -> void:
	data.weakness_action = WEAKNESS[color]
	data.color_name = COLOR_LABELS[color]
