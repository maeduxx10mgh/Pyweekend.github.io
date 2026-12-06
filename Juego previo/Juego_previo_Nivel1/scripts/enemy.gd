## Enemigo (diablito) con el que se combate. Guarda sus datos (vida, daño); las reglas están en combat_manager.gd.
## Es un StaticBody2D con un hijo "Interactable"; al pulsar E empieza el combate.
## La vida se mide en golpes: hits_to_defeat = 2 muere con 2 dardos.
class_name Enemy
extends StaticBody2D

## Se emite al ser derrotado, justo antes de desaparecer.
signal defeated

@export var enemy_name: String = "Diablito"
@export var hits_to_defeat: int = 2   ## Golpes para derrotarlo
@export var attack_damage: int = 1    ## Vida que quita al jugador por ataque
@export var player_hp: int = 0        ## Vida del jugador aquí (0 = la del CombatManager)
## Para el combate animado (enemy_catalog.gd): "rojo", "azul", "verde" o "jefe".
@export var catalog_id: String = "rojo"
@export var combat_hp: int = 0   ## Vida en combate animado (0 = la del catálogo)

var hits_taken: int = 0  # Golpes recibidos

## Opcional: usa las animaciones "Quieto_*" y "Muerte" si existen.
@onready var _sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

const DEATH_ANIM := &"Muerte"


func _ready() -> void:
	# Reproduce la animación de reposo.
	if _sprite != null and _sprite.sprite_frames != null and _sprite.animation != DEATH_ANIM:
		_sprite.play()

	# Es sólido: el jugador no lo atraviesa.
	collision_layer = 0
	set_collision_layer_value(Player.LAYER_WORLD, true)
	collision_mask = 0

	# El hijo con la zona de interacción se llama "Interactable".
	var interactable := get_node_or_null("Interactable") as Interactable
	if interactable == null:
		push_warning("Enemy '%s' necesita un hijo llamado 'Interactable'." % name)
		return
	interactable.interacted.connect(_on_interacted)


## Daño de un arma; los enemigos con debilidad lo cambian.
func damage_from(_weapon_id: String, base_damage: int) -> int:
	return base_damage


## Datos para el combate animado. Los hijos pueden cambiarlo.
func combat_data() -> EnemyData:
	var data := EnemyCatalog.create(catalog_id)
	data.display_name = enemy_name
	if combat_hp > 0:
		data.max_hp = combat_hp
	_fill_combat_look(data)
	data.on_hit = _combat_hit.bind(data)
	return data


## Color, debilidad y tinte actuales (los de color lo sobrescriben).
func _fill_combat_look(_data: EnemyData) -> void:
	pass


## Cada golpe en el combate animado cuenta aquí (el jefe cambia de color).
func _combat_hit(data: EnemyData) -> void:
	take_hit(1)
	_fill_combat_look(data)


## Nombre que se muestra durante el combate.
func combat_name() -> String:
	return enemy_name


## Recibe un golpe; mini() evita pasarse del máximo.
func take_hit(amount: int = 1) -> void:
	hits_taken = mini(hits_taken + amount, hits_to_defeat)


func is_defeated() -> bool:
	return hits_taken >= hits_to_defeat


## Golpes que le faltan para caer.
func hits_left() -> int:
	return hits_to_defeat - hits_taken


## Derrota: avisa, reproduce "Muerte" si la hay y se elimina.
func defeat() -> void:
	defeated.emit()
	var interactable := get_node_or_null("Interactable") as Interactable
	if interactable != null:
		interactable.enabled = false  # Ya no se puede combatir
	if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(DEATH_ANIM):
		_sprite.play(DEATH_ANIM)
		await _sprite.animation_finished
	queue_free()


## Si el jugador pierde el combate, el enemigo se recupera por completo.
func reset() -> void:
	hits_taken = 0


## El Player interactuó: pide al CombatManager que empiece el combate.
func _on_interacted(player: Node) -> void:
	# Lo busca por grupo y sin tipo, para que Enemy y CombatManager no dependan entre sí.
	var manager := get_tree().get_first_node_in_group("combat_manager")
	if manager == null:
		push_warning("No hay un CombatManager en la escena: arrastra scenes/combat_manager.tscn al nivel.")
		return
	manager.start_combat(self, player)
