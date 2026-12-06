## Puerta entre salas, con retorno y atajos.
## Cada puerta tiene door_id y apunta a otra con target_scene + target_door_id; el jugador aparece
## junto a la puerta de destino (spawn_offset). Sin target_scene lleva a otra puerta de la misma sala.
## Atajo: mismo shortcut_flag en los dos lados; opens_shortcut = true donde se abre y false donde espera.
## Queda abierto para siempre (GameState).
class_name Door
extends WorldObject

@export_file("*.tscn") var target_scene: String = ""  ## Sala destino
@export var door_id: String = ""         ## Nombre de esta puerta (único en su sala)
@export var target_door_id: String = ""  ## Puerta de destino donde aparece el jugador
@export var spawn_offset: Vector2 = Vector2(0, 32)  ## Dónde aparece al llegar
@export var prompt_text: String = "Entrar"

@export_group("Bloqueo")
## Objeto necesario para pasar (vacío = ninguno).
@export var required_item: String = ""  ## "cerbatana", "dardo_fuego" o "agua_bendita"
## Bandera de GameState para pasar (vacío = ninguna).
@export var required_flag: String = ""
@export var locked_message: String = "La puerta está cerrada."

@export_group("Atajo")
@export var shortcut_flag: String = ""   ## Ej: "atajo_laberinto"
@export var opens_shortcut: bool = true  ## true = este lado abre el atajo; false = espera
@export var shortcut_closed_message: String = "Está cerrada desde el otro lado."
@export var shortcut_opened_message: String = "Abriste un atajo hacia el laberinto."


func _ready() -> void:
	super()
	add_to_group("doors")
	interactable.prompt = prompt_text
	if GameState.take_pending_door(door_id):
		_place_player.call_deferred()  # El jugador ya existe al final del fotograma


func _default_color() -> Color:
	return Color(0.3, 0.18, 0.08)


## "" si se puede pasar; si no, el motivo.
func get_lock_message() -> String:
	if required_item != "" and not Inventory.has_item(required_item):
		return locked_message
	if required_flag != "" and not GameState.has_flag(required_flag):
		return locked_message
	if shortcut_flag != "" and not opens_shortcut and not GameState.has_flag(shortcut_flag):
		return shortcut_closed_message
	return ""


func _on_interacted(_player: Node) -> void:
	var lock := get_lock_message()
	if lock != "":
		GameEvents.bus().message.emit(lock)
		return

	if shortcut_flag != "" and opens_shortcut and not GameState.has_flag(shortcut_flag):
		GameState.set_flag(shortcut_flag)
		GameEvents.bus().message.emit(shortcut_opened_message)

	if target_scene == "":
		_go_to_door_in_this_room()
	else:
		GameState.change_room(target_scene, target_door_id)


## Pone al jugador junto a esta puerta, mirando hacia afuera.
func _place_player() -> void:
	var player := WorldObject.find_player(self)
	if player == null:
		return
	player.global_position = global_position + spawn_offset
	if spawn_offset != Vector2.ZERO:
		player.facing = spawn_offset.normalized()


func _go_to_door_in_this_room() -> void:
	for node in get_tree().get_nodes_in_group("doors"):
		if node is Door and node != self and node.door_id == target_door_id:
			node._place_player()
			return
	push_warning("Door '%s': no hay ninguna puerta con door_id = '%s' en esta sala." % [name, target_door_id])
