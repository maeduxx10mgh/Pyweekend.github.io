## Objeto que se recoge (cerbatana, agua bendita...).
## Eliges qué da con item_id y el script configura el Interactable hijo.
class_name Pickup
extends Node2D

## Qué objeto da (si es nuevo, agrégalo también en Inventory.INFO).
@export_enum("cerbatana", "dardo_fuego", "agua_bendita") var item_id: String = "cerbatana"
## Texto que ve el jugador. Vacío = "Recoger <objeto>".
@export var prompt: String = ""
## true = desaparece al recogerlo, false = se queda.
@export var remove_on_pickup: bool = true

# Busca el nodo por su nombre único, aunque muevas los nodos.
@onready var _interactable: Interactable = %Interactable


func _ready() -> void:
	_interactable.give_item = item_id        # Al interactuar da este objeto
	_interactable.one_shot = true            # Solo una vez
	_interactable.prompt = prompt if prompt != "" else "Recoger " + Inventory.get_display_name(item_id)
	if remove_on_pickup:
		_interactable.node_to_free = self    # Al recogerlo se elimina toda la escena

	# Con tu propio sprite el cuadrado amarillo desaparece.
	var placeholder := get_node_or_null("Sprite") as ColorRect
	if placeholder != null:
		for child in get_children():
			if child is Sprite2D or child is AnimatedSprite2D:
				placeholder.hide()
				break
