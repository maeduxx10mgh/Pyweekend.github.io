## Diablito que ataca cuando el jugador entra en su zona (Nivel 2).
## Zona redonda (detection_radius) o rectangular (zone_size) para tapar todo el pasillo.
## Si pierdes, retrocedes fuera de la zona. Sin cerbatana no ataca.
class_name AmbushDevil
extends Enemy

@export var detection_radius: float = 64.0  ## Zona redonda, en px
## Si no es (0, 0), la zona es un rectángulo y se ignora detection_radius.
@export var zone_size: Vector2 = Vector2.ZERO
@export var alert_message: String = "¡Un diablito te descubrió!"

var _player: Player = null
var _armed: bool = true  # false = ya atacó; se rearma al salir de la zona
var _safe_position := Vector2.ZERO
var _has_safe_position := false


func _physics_process(_delta: float) -> void:
	if is_defeated():
		return
	if not is_instance_valid(_player):
		_player = WorldObject.find_player(self)
		if _player == null:
			return

	if not _is_in_zone(_player.global_position):
		_armed = true
		_safe_position = _player.global_position
		_has_safe_position = true
		return

	# controls_enabled = false: ya está en combate, cayendo o en un diálogo
	if _armed and _player.controls_enabled and Inventory.has_item(Inventory.CERBATANA):
		_armed = false
		GameEvents.bus().message.emit(alert_message)
		_on_interacted(_player)  # Igual que pulsar E


## El jugador perdió: el diablito se recupera y el jugador sale de la zona.
func reset() -> void:
	super()
	if is_instance_valid(_player) and _has_safe_position:
		_player.global_position = _safe_position


func _is_in_zone(point: Vector2) -> bool:
	if zone_size != Vector2.ZERO:
		return Rect2(global_position - zone_size / 2.0, zone_size).has_point(point)
	return global_position.distance_to(point) <= detection_radius
