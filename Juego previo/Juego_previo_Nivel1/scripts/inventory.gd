## Inventario global del jugador. Es static: no necesita Autoload y sobrevive al cambiar de escena.
## Cada cambio avisa por GameEvents.bus() y el HUD se actualiza solo.
class_name Inventory
extends RefCounted

# IDs de los objetos. Usa siempre las constantes (Inventory.CERBATANA):
# si te equivocas, Godot marca el error; con texto falla en silencio.
const CERBATANA := "cerbatana"
const DARDO_FUEGO := "dardo_fuego"
const AGUA_BENDITA := "agua_bendita"

# Datos de cada objeto: "name" (cómo se ve) y "message" (al conseguirlo).
# Para agregar uno: constante arriba, entrada aquí y, si usas Pickup, en el @export_enum de pickup.gd.
const INFO := {
	CERBATANA: {
		"name": "Cerbatana",
		"message": "Recogiste la cerbatana. En combate: [1] lanzar un dardo.",
	},
	DARDO_FUEGO: {
		"name": "Dardo de fuego",
		"message": "¡Dardos de fuego desbloqueados! En combate: [3]. También queman la madera.",
	},
	AGUA_BENDITA: {
		"name": "Agua bendita",
		"message": "Obtuviste la botella de agua bendita. En combate: [4].",
	},
}

# Lo que tiene el jugador, en orden.
static var _items: Array[String] = []


## Agrega un objeto. true si era nuevo.
static func add_item(id: String) -> bool:
	if not is_known(id):
		# No frena el juego pero avisa: casi seguro es un error de tipeo.
		push_warning("Inventory: el objeto '%s' no existe en Inventory.INFO" % id)
	if _items.has(id):
		return false
	_items.append(id)
	GameEvents.bus().item_added.emit(id)  # Avisa al HUD
	return true


## ¿Tiene este objeto?
static func has_item(id: String) -> bool:
	return _items.has(id)


## Copia de la lista (así nadie modifica el inventario sin querer).
static func get_items() -> Array[String]:
	return _items.duplicate()


## ¿Está este id en INFO? Detecta errores de tipeo.
static func is_known(id: String) -> bool:
	return INFO.has(id)


## Nombre para mostrar. Si el id no existe devuelve el mismo id.
static func get_display_name(id: String) -> String:
	if INFO.has(id):
		return INFO[id]["name"]
	return id


## Mensaje al conseguirlo (vacío si el id no existe).
static func get_message(id: String) -> String:
	if INFO.has(id):
		return INFO[id]["message"]
	return ""


## Vacía el inventario (partida nueva).
static func reset() -> void:
	_items.clear()
	GameEvents.bus().inventory_cleared.emit()


## Recupera los objetos guardados sin mensajes; el HUD redibuja con inventory_cleared.
static func restore(ids: Array) -> void:
	for id in ids:
		if id is String and not _items.has(id):
			_items.append(id)
	GameEvents.bus().inventory_cleared.emit()
