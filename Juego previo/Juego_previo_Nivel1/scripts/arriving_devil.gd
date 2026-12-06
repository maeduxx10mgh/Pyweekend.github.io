## Diablito obligatorio del Nivel 3: espera fuera de pantalla y entra caminando cuando el jugador baja con el fuego.
## Pon un Marker2D en trigger_point (pie de la escalera). Para hacerlo obligatorio, agrégalo a "guardians"
## de la BurnableWood de la salida. Después se comporta como un AmbushDevil.
class_name ArrivingDevil
extends AmbushDevil

@export var trigger_point: Node2D  ## Aparece al acercarse el jugador aquí
@export var trigger_radius: float = 48.0
@export var appear_with_item: String = Inventory.DARDO_FUEGO
@export var arrive_seconds: float = 1.2
@export var stop_distance: float = 40.0  ## Distancia a la que se detiene

var _arrived := false
var _arriving := false
var _cached_player: Player = null  # Se busca una vez (find_player recorre la sala)


func _ready() -> void:
	super()
	if trigger_point == null:
		push_warning("ArrivingDevil '%s': falta asignar trigger_point." % name)
	_set_present(false)


func _physics_process(delta: float) -> void:
	if _arrived:
		super(delta)
		return
	if _arriving or trigger_point == null:
		return
	if not is_instance_valid(_cached_player):
		_cached_player = WorldObject.find_player(self)
	var player := _cached_player
	if player == null or not player.controls_enabled:
		return
	if not Inventory.has_item(Inventory.CERBATANA) or not Inventory.has_item(appear_with_item):
		return
	if player.global_position.distance_to(trigger_point.global_position) <= trigger_radius:
		_arrive(player)


func _arrive(player: Player) -> void:
	_arriving = true
	player.controls_enabled = false  # Mira cómo llega
	visible = true
	GameEvents.bus().message.emit(alert_message)

	var from_player := player.global_position.direction_to(global_position)
	var tween := create_tween()
	tween.tween_property(self, "global_position", player.global_position + from_player * stop_distance, arrive_seconds)
	await tween.finished

	_set_present(true)
	_arrived = true
	_armed = false  # Este primer combate empieza aquí
	player.controls_enabled = true
	_on_interacted(player)


## Fuera de escena: invisible, sin colisión ni zona de E.
func _set_present(on: bool) -> void:
	visible = on
	set_collision_layer_value(Player.LAYER_WORLD, on)
	var interactable := get_node_or_null("Interactable") as Interactable
	if interactable != null:
		interactable.enabled = on
