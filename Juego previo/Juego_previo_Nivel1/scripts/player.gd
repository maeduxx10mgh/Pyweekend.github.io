## Jugador (hijo de Cantuña), vista top-down 2D: se mueve con WASD, choca con lo sólido e interactúa con E.
## Nodos (ya listos en scenes/player.tscn): CollisionShape2D, InteractionArea (la "mano"), PromptLabel
## y un AnimatedSprite2D opcional con animaciones "Quieto_<Dir>" y "Correr_<Dir>" (Abajo, Arriba, Der, Izq).
class_name Player
extends CharacterBody2D

## Texto de interacción actual, para HUDs ("" = nada cerca).
signal prompt_changed(text: String)

@export var speed: float = 140.0          ## px/seg
@export var interact_reach: float = 20.0  ## Alcance de la mano (px)

# Capas de físicas
const LAYER_WORLD := 1         # Paredes, mesas, diablitos... todo lo sólido
const LAYER_PLAYER := 2        # El propio jugador
const LAYER_INTERACTABLE := 3  # Zonas Interactable

# Acciones de input; se crean solas si no existen en Project Settings.
const ACTIONS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"interact": [KEY_E],
	# Combate por turnos (las usa combat_manager.gd)
	"combat_dart": [KEY_1, KEY_KP_1],    # Lanzar dardo
	"combat_poncho": [KEY_2, KEY_KP_2],  # Cubrirse con el poncho
	"combat_fire": [KEY_3, KEY_KP_3],    # Dardo de fuego (si está desbloqueado)
	"combat_water": [KEY_4, KEY_KP_4],   # Agua bendita (si la tiene)
}

## Ponlo en false en combates, diálogos y cinemáticas.
var controls_enabled: bool = true
## Última dirección en la que miró.
var facing: Vector2 = Vector2.DOWN

var _target: Interactable = null  # Interactable más cercano (o null)

@onready var _interaction_area: Area2D = $InteractionArea
@onready var _prompt_label: Label = $PromptLabel
@onready var _sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D  # opcional


func _ready() -> void:
	_setup_input_actions()
	_setup_physics()
	_prompt_label.hide()


func _physics_process(_delta: float) -> void:
	# --- Movimiento ---
	# get_vector() ya normaliza: en diagonal no va más rápido.
	var direction := Vector2.ZERO
	if controls_enabled:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if direction != Vector2.ZERO:
		facing = direction
		# La mano se coloca delante aunque una pared bloquee, para poder mirar una mesa pegada.
		_interaction_area.position = facing * interact_reach

	velocity = direction * speed
	move_and_slide()  # Choca y se desliza

	_update_animation(direction != Vector2.ZERO)
	_update_target()


func _unhandled_input(event: InputEvent) -> void:
	if controls_enabled and event.is_action_pressed("interact") and is_instance_valid(_target):
		get_viewport().set_input_as_handled()
		_target.interact(self)


## Elige la animación según hacia dónde mira y si se mueve. Sin AnimatedSprite2D no hace nada.
func _update_animation(is_moving: bool) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return

	var dir: String
	if absf(facing.x) >= absf(facing.y):  # En diagonal gana el lado (se ve mejor)
		dir = "Der" if facing.x > 0.0 else "Izq"
	else:
		dir = "Abajo" if facing.y > 0.0 else "Arriba"

	var anim := StringName(("Correr_" if is_moving else "Quieto_") + dir)
	if not _sprite.sprite_frames.has_animation(anim):
		return  # Nombre mal escrito: no rompemos el juego
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)


## Elige el Interactable más cercano a la mano y actualiza el texto de ayuda.
func _update_target() -> void:
	var best: Interactable = null
	var best_dist := INF

	if controls_enabled:
		for area in _interaction_area.get_overlapping_areas():
			var candidate := area as Interactable
			if candidate == null or not candidate.enabled or candidate.is_queued_for_deletion():
				continue
			var dist := _interaction_area.global_position.distance_squared_to(candidate.global_position)
			if dist < best_dist:
				best = candidate
				best_dist = dist

	if best == _target:
		return  # Sin cambios

	_target = best
	var text := "" if best == null else "[E] " + best.prompt
	_prompt_label.text = text
	_prompt_label.visible = text != ""
	prompt_changed.emit(text)


## Configura capas y máscaras por código.
func _setup_physics() -> void:
	motion_mode = MOTION_MODE_FLOATING  # Top-down, sin gravedad

	# El cuerpo choca solo con la capa World.
	collision_layer = 0
	set_collision_layer_value(LAYER_PLAYER, true)
	collision_mask = 0
	set_collision_mask_value(LAYER_WORLD, true)

	# La mano solo detecta Interactables.
	_interaction_area.collision_layer = 0
	_interaction_area.collision_mask = 0
	_interaction_area.set_collision_mask_value(LAYER_INTERACTABLE, true)
	_interaction_area.monitorable = false


## Crea las teclas por código si no están en el Input Map.
func _setup_input_actions() -> void:
	for action in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key  # Física: WASD funciona en cualquier teclado
			InputMap.action_add_event(action, ev)
