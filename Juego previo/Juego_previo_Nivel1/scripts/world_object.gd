## Base de los objetos del mapa que se usan con E: madera, linternas, puertas, último ladrillo.
## Crea lo que falte: Interactable (más grande que size), Body si solid = true y un rectángulo de color si no hay sprite.
## Con tu Sprite2D o AnimatedSprite2D como hijo, el rectángulo desaparece.
class_name WorldObject
extends Node2D

const INTERACT_MARGIN := Vector2(16, 16)  # Zona de E un poco más grande

@export var size: Vector2 = Vector2(32, 32)  ## Tamaño (colisión y rectángulo)
@export var solid: bool = true               ## true = no se atraviesa
@export var placeholder_color: Color = Color(0, 0, 0, 0)  ## Transparente = color por defecto del tipo

var interactable: Interactable
var body: StaticBody2D


func _ready() -> void:
	interactable = get_node_or_null("Interactable") as Interactable
	if interactable == null:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		interactable.add_child(_rect_shape(size + INTERACT_MARGIN))
		add_child(interactable)
	interactable.interacted.connect(_on_interacted)

	body = get_node_or_null("Body") as StaticBody2D
	if body == null and solid:
		body = StaticBody2D.new()
		body.name = "Body"
		body.add_child(_rect_shape(size))
		add_child(body)
	if body != null:
		body.collision_layer = 0
		body.set_collision_layer_value(Player.LAYER_WORLD, true)
		body.collision_mask = 0
	queue_redraw()


## Lo sobrescriben los hijos: qué pasa al pulsar E.
func _on_interacted(_player: Node) -> void:
	pass


## Color del rectángulo de cada tipo.
func _default_color() -> Color:
	return Color(0.5, 0.5, 0.5)


func _draw() -> void:
	if _has_visual():
		return
	var color := placeholder_color if placeholder_color.a > 0.0 else _default_color()
	draw_rect(Rect2(-size / 2.0, size), color)


## Activa o desactiva la colisión (set_deferred: no se puede en medio de las físicas).
func set_solid(on: bool) -> void:
	if body == null:
		return
	for child in body.get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", not on)


## Desaparece con fundido y se elimina (tint = color previo).
func vanish(tint: Color = Color.WHITE, seconds: float = 0.6) -> void:
	interactable.enabled = false
	set_solid(false)
	var tween := create_tween()
	tween.tween_property(self, "modulate", tint, seconds * 0.4)
	tween.tween_property(self, "modulate:a", 0.0, seconds * 0.6)
	tween.tween_callback(queue_free)


## Busca al jugador en la sala actual.
static func find_player(from: Node) -> Player:
	var scene := from.get_tree().current_scene
	if scene == null:
		return null
	for node in scene.find_children("*", "CharacterBody2D", true, false):
		if node is Player:
			return node
	return null


func _has_visual() -> bool:
	for child in get_children():
		if child is Sprite2D or child is AnimatedSprite2D or child is Polygon2D or child is TextureRect:
			return true
	return false


static func _rect_shape(rect_size: Vector2) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = rect_size
	shape.shape = rect
	return shape
