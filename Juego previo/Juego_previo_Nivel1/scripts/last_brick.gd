## El último ladrillo (final del juego): quitarlo libera el alma del padre de Cantuña.
## Solo se puede tras vencer al diablo mayor (bandera JEFE_DERROTADO).
## Al quitarlo bloquea los controles, muestra el mensaje, emite "removed" y pasa a ending_scene si hay.
class_name LastBrick
extends WorldObject

## Se emite al retirar el ladrillo (para la cinemática final).
signal removed

## Bandera necesaria (vacío = siempre se puede).
@export var required_flag: String = GameState.JEFE_DERROTADO
@export_file("*.tscn") var ending_scene: String = ""  ## Cinemática o créditos (opcional)
@export var ending_delay: float = 2.5

@export_group("Textos")
@export var prompt: String = "Quitar el último ladrillo"
@export var locked_message: String = "El ladrillo no se mueve. El poder del diablo mayor aún lo sostiene."
@export var remove_message: String = "Retiras el último ladrillo... El alma de Cantuña es libre."


func _ready() -> void:
	super()
	interactable.prompt = prompt
	if GameState.has_flag(GameState.LADRILLO_RETIRADO):
		queue_free()


func _default_color() -> Color:
	return Color(0.65, 0.3, 0.2)  # Color ladrillo


func _on_interacted(player: Node) -> void:
	if required_flag != "" and not GameState.has_flag(required_flag):
		GameEvents.bus().message.emit(locked_message)
		return

	GameState.set_flag(GameState.LADRILLO_RETIRADO)
	interactable.enabled = false
	var hero := player as Player
	if hero != null:
		hero.controls_enabled = false
	GameEvents.bus().message.emit(remove_message)
	GameEvents.bus().objective_changed.emit("")
	removed.emit()

	# El ladrillo sale hacia el jugador y se desvanece.
	var tween := create_tween()
	tween.tween_property(self, "position", position + Vector2(0, 8), 0.6)
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
	await tween.finished
	set_solid(false)
	await get_tree().create_timer(ending_delay).timeout

	if ending_scene != "":
		GameState.change_room(ending_scene)
	elif is_instance_valid(hero):
		hero.controls_enabled = true
