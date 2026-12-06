## Zona de interacción: va como hijo de cualquier cosa con la que el Player pueda pulsar E.
## El objeto (sprite y colisión sólida) es el padre; esta zona solo marca dónde se puede interactuar.
## Area2D + CollisionShape2D, un poco más grande que el objeto.
class_name Interactable
extends Area2D

## Se emite cuando la interacción funciona (iniciar combate, abrir diálogo...).
signal interacted(player: Node)
## Se emite si falta el objeto requerido (el mensaje sale solo en pantalla).
signal blocked(player: Node, message: String)

const LAYER_INTERACTABLE := 3  # Capa de físicas 3 = Interactable

@export var prompt: String = "Interactuar"  ## Texto: "[E] <prompt>"
@export var enabled: bool = true            ## false = el Player lo ignora
@export var one_shot: bool = false          ## true = se desactiva tras usarse

@export_group("Objetos")
@export var required_item: String = ""      ## Ej: "dardo_fuego" para quemar madera
@export var locked_message: String = "Te falta algo para hacer esto."
@export var give_item: String = ""          ## Ej: "cerbatana" al recogerla

@export_group("Efectos")
@export var node_to_free: Node              ## Se elimina al interactuar


func _ready() -> void:
	add_to_group("interactables")
	# Solo necesita ser detectada.
	collision_layer = 0
	set_collision_layer_value(LAYER_INTERACTABLE, true)
	collision_mask = 0
	monitoring = false

	# Avisa si el id de un objeto está mal escrito.
	_check_item_id(required_item, "required_item")
	_check_item_id(give_item, "give_item")


## Lo llama el Player al pulsar E. Devuelve true si funcionó.
func interact(player: Node) -> bool:
	if not enabled:
		return false

	# ¿Falta un objeto requerido?
	if required_item != "" and not Inventory.has_item(required_item):
		blocked.emit(player, locked_message)
		GameEvents.bus().message.emit(locked_message)  # El HUD lo muestra
		return false

	if give_item != "":
		Inventory.add_item(give_item)

	interacted.emit(player)

	if is_instance_valid(node_to_free):
		node_to_free.queue_free()
	if one_shot:
		enabled = false
	return true


## Si el id no está en Inventory.INFO, casi seguro es un error de tipeo.
func _check_item_id(id: String, property: String) -> void:
	if id != "" and not Inventory.is_known(id):
		push_warning("Interactable '%s': %s = '%s' no existe en Inventory.INFO" % [name, property, id])
