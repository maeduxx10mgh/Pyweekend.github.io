## Combate por turnos. Cada turno el jugador elige una acción:
##   [1] dardo (cerbatana, quita 1 golpe) | [2] poncho (bloquea el siguiente ataque)
##   [3] dardo de fuego (tras el cáliz) | [4] agua bendita (con la botella, no se gasta)
## Algunos enemigos reciben doble daño del arma correcta (color_devil.gd). Luego ataca el enemigo.
## Ganas si se queda sin golpes; pierdes si te quedas sin vida.
## Dos modos, se elige solo: animado (combat_ui.gd, si existen las imágenes de UI_ASSETS) o clásico (panel de texto, de reserva).
## Los dos terminan igual: enemy.defeat() / enemy.reset() y las señales combat_started / combat_finished.
## Arrastra scenes/combat_manager.tscn a cada nivel. Los números son de prueba: ajústalos en el Inspector.
class_name CombatManager
extends CanvasLayer

## El combate empezó contra este enemigo.
signal combat_started(enemy: Enemy)
## Empieza un turno del jugador (turn = 1, 2, 3...). Útil para tutoriales.
signal turn_started(turn: int)
## El combate terminó. won = true si ganó el jugador.
signal combat_finished(won: bool)

## Estados del combate (enum: nombres que Godot guarda como números).
enum State { IDLE, PLAYER_TURN, ENEMY_TURN }

## Imágenes necesarias para el combate animado; si falta alguna se usa el clásico.
const UI_ASSETS := [
	"env/battle_bg.png", "fx/dart.png", "fx/dart_fire.png", "fx/flask.png", "fx/holy_splash.png",
	"fx/impact.png", "fx/scare.png", "fx/flame.png", "fx/shield.png",
]
const UI_ASSETS_DIR := "res://assets/sprites/"
const UI_FONT := "res://assets/fonts/pixelcraft.ttf"

const DART_DAMAGE := 1       # Golpes del dardo normal
const FIRE_DART_DAMAGE := 1  # Golpes del dardo de fuego
const WATER_DAMAGE := 1      # Golpes del agua bendita

@export var player_max_hp: int = 3       ## Vida del jugador por combate
## true = combate animado si están todas las imágenes; false = siempre clásico.
@export var animated_combat: bool = true
@export var player_stats_hp: int = 30    ## Vida en el combate animado
## Ayuda por turno del combate animado (como turn_hints, sin teclas 1-4).
@export var animated_hints: Array[String] = []
@export var turn_delay: float = 0.8      ## Pausa entre acciones (s)
## Ayuda por turno: el elemento 0 va en el turno 1, etc. Vacío = "Tu turno."
@export var turn_hints: Array[String] = []

var state: State = State.IDLE

var _enemy: Enemy = null
var _player: Player = null
var _player_hp: int = 0
var _max_hp: int = 0  # player_max_hp o la del enemigo
var _turn: int = 0
var _blocking: bool = false  # true = se cubre con el poncho este turno

# "%Nombre" = nodo con nombre único en la escena.
@onready var _panel: Control = %Panel
@onready var _status_label: Label = %StatusLabel
@onready var _log_label: Label = %LogLabel
@onready var _options_label: Label = %OptionsLabel


func _ready() -> void:
	add_to_group("combat_manager")  # Así los Enemy nos encuentran
	TurnCombat.item_checker = Inventory.has_item  # Las acciones dependen del inventario
	_panel.hide()


# ---------------------------------------------------------------------------
# INICIO Y FIN
# ---------------------------------------------------------------------------

## Lo llama el Enemy cuando el jugador interactúa con él.
func start_combat(enemy: Enemy, player: Player) -> void:
	if state != State.IDLE or enemy == null or player == null:
		return  # Ya hay combate (o faltan datos)

	_enemy = enemy
	_player = player
	if animated_combat and _animated_assets_ready():
		_start_animated(enemy, player)
		return
	_max_hp = enemy.player_hp if enemy.player_hp > 0 else player_max_hp
	_player_hp = _max_hp
	_turn = 0
	_player.controls_enabled = false  # No camina mientras combate
	_panel.show()
	combat_started.emit(enemy)
	_start_player_turn()


## Cierra el combate; await pausa unos segundos para leer el resultado sin congelar el juego.
func _end_combat(won: bool) -> void:
	state = State.ENEMY_TURN  # Bloquea teclas durante la pausa
	if won:
		_say("¡Derrotaste a %s!" % _enemy.enemy_name)
	else:
		_say("%s te derrotó... ¡Inténtalo de nuevo!" % _enemy.enemy_name)
	await _wait()

	var enemy := _enemy
	_enemy = null
	if is_instance_valid(enemy):
		if won:
			enemy.defeat()
		else:
			enemy.reset()

	_panel.hide()
	if is_instance_valid(_player):
		_player.controls_enabled = true
	state = State.IDLE
	combat_finished.emit(won)


## ¿Están todas las imágenes del combate animado?
func _animated_assets_ready() -> bool:
	if not ResourceLoader.exists(UI_FONT):
		return false
	for file: String in UI_ASSETS:
		if not ResourceLoader.exists(UI_ASSETS_DIR + file):
			return false
	if not ResourceLoader.exists(UI_ASSETS_DIR + "ui/heart.png"):
		return false
	for action in ["golpe", "cerbatana", "dardo_fuego", "agua_bendita", "defender", "huir", "continuar", "salir", "rejugar"]:
		for state in ["normal", "hover", "pressed", "disabled"]:
			if not ResourceLoader.exists(UI_ASSETS_DIR + "ui/btn_%s_%s.png" % [action, state]):
				return false
	return true


## Combate animado: CombatUI hace todo y devuelve un TurnCombat.Result.
func _start_animated(enemy: Enemy, player: Player) -> void:
	state = State.ENEMY_TURN  # Bloquea el modo clásico
	_player.controls_enabled = false
	_panel.hide()
	PlayerStats.reset(player_stats_hp)  # player_hp del Enemy es de golpes, no de PV
	combat_started.emit(enemy)

	var ui := CombatUI.new()
	ui.setup(enemy.combat_data(), animated_hints)
	add_child(ui)
	var result: int = await ui.finished

	# VICTORY = ganó; DEFEAT / RETREAT / FLED = el enemigo se recupera.
	var won := result == TurnCombat.Result.VICTORY
	_enemy = null
	if is_instance_valid(enemy):
		if won:
			enemy.defeat()
		else:
			enemy.reset()
	if is_instance_valid(player):
		player.controls_enabled = true
	state = State.IDLE
	combat_finished.emit(won)


# ---------------------------------------------------------------------------
# TURNO DEL JUGADOR
# ---------------------------------------------------------------------------

func _start_player_turn() -> void:
	state = State.PLAYER_TURN
	_turn += 1
	_blocking = false
	_say(turn_hints[_turn - 1] if _turn <= turn_hints.size() else "Tu turno.")
	_refresh_ui()
	turn_started.emit(_turn)


## Recibe las teclas que nadie usó; solo importan en el turno del jugador.
func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLAYER_TURN:
		return

	if event.is_action_pressed("combat_dart"):
		_throw_dart("Dardo", Inventory.CERBATANA, DART_DAMAGE)
	elif event.is_action_pressed("combat_poncho"):
		_use_poncho()
	elif event.is_action_pressed("combat_fire"):
		_throw_dart("Dardo de fuego", Inventory.DARDO_FUEGO, FIRE_DART_DAMAGE)
	elif event.is_action_pressed("combat_water"):
		_throw_dart("Agua bendita", Inventory.AGUA_BENDITA, WATER_DAMAGE)


## Ataca con un arma (required_item = lo que hace falta tener).
func _throw_dart(weapon: String, required_item: String, damage: int) -> void:
	if not Inventory.has_item(required_item):
		_say("Aún no tienes: %s." % Inventory.get_display_name(required_item))
		return  # No gasta el turno

	state = State.ENEMY_TURN  # Bloquea teclas mientras se resuelve
	# Se calcula antes de take_hit: el jefe cambia de color al recibir el golpe.
	var dealt := _enemy.damage_from(required_item, damage)
	_enemy.take_hit(dealt)
	_say("Usas: %s. %s" % [weapon.to_lower(), "¡Golpe doble!" if dealt > damage else "¡Impacto!"])
	_refresh_ui()
	await _wait()

	if _enemy.is_defeated():
		_end_combat(true)
	else:
		_enemy_turn()


## El poncho gasta el turno pero anula el siguiente ataque.
func _use_poncho() -> void:
	state = State.ENEMY_TURN
	_blocking = true
	_say("Te cubres con el poncho.")
	_refresh_ui()
	await _wait()
	_enemy_turn()


# ---------------------------------------------------------------------------
# TURNO DEL ENEMIGO
# ---------------------------------------------------------------------------

func _enemy_turn() -> void:
	if _blocking:
		_say("¡El poncho bloquea el ataque de %s!" % _enemy.enemy_name)
	else:
		_player_hp = maxi(_player_hp - _enemy.attack_damage, 0)
		_say("%s te ataca (-%d de vida)." % [_enemy.enemy_name, _enemy.attack_damage])
	_blocking = false
	_refresh_ui()
	await _wait()

	if _player_hp <= 0:
		_end_combat(false)
	else:
		_start_player_turn()


# ---------------------------------------------------------------------------
# PANTALLA
# ---------------------------------------------------------------------------

## Pausa sin congelar el juego (await detiene solo esta función).
func _wait() -> void:
	await get_tree().create_timer(turn_delay).timeout


func _say(text: String) -> void:
	_log_label.text = text


## Redibuja la vida de ambos y las opciones.
func _refresh_ui() -> void:
	if _enemy == null:
		return
	_status_label.text = "%s  Vida %d/%d        Tú  Vida %d/%d" % [
		_enemy.combat_name(), _enemy.hits_left(), _enemy.hits_to_defeat, _player_hp, _max_hp]
	_options_label.text = _options_text() if state == State.PLAYER_TURN else ""


## Arma el texto de opciones según lo desbloqueado (el dardo de fuego aparece al conseguirlo).
func _options_text() -> String:
	var options := PackedStringArray()
	if Inventory.has_item(Inventory.CERBATANA):
		options.append("[1] Dardo")
	options.append("[2] Poncho")
	if Inventory.has_item(Inventory.DARDO_FUEGO):
		options.append("[3] Dardo de fuego")
	if Inventory.has_item(Inventory.AGUA_BENDITA):
		options.append("[4] Agua bendita")
	return "   ".join(options)
