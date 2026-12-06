## Oscuridad de la sala (Nivel 4). Cada linterna la aclara; con todas se ven los huecos.
## Va en un CanvasModulate, uno por sala. Para iluminar la puerta, ponle un PointLight2D al lado.
class_name DarkRoom
extends CanvasModulate

@export var dark_color: Color = Color(0.08, 0.08, 0.12)  ## Sin linternas
@export var lit_color: Color = Color(0.8, 0.78, 0.75)    ## Todas encendidas
@export var all_lit_message: String = "La sala está iluminada. ¡Cuidado con los huecos!"

var _lanterns: Array[Lantern] = []
var _all_lit := false


func _ready() -> void:
	color = dark_color
	# Esperamos al final del fotograma para que las linternas estén listas.
	_connect_lanterns.call_deferred()


func _connect_lanterns() -> void:
	for node in get_tree().get_nodes_in_group("lanterns"):
		if node is Lantern and not _lanterns.has(node):
			_lanterns.append(node)
			node.lit.connect(_update.bind(true))
	_update(false)  # Linternas ya encendidas (partida guardada)


func _update(animated: bool) -> void:
	if _lanterns.is_empty():
		return
	var lit_count := 0
	for lantern in _lanterns:
		if is_instance_valid(lantern) and lantern.is_lit():
			lit_count += 1
	var target := dark_color.lerp(lit_color, float(lit_count) / _lanterns.size())

	if animated:
		create_tween().tween_property(self, "color", target, 0.6)
	else:
		color = target

	if lit_count == _lanterns.size() and not _all_lit:
		_all_lit = true
		if animated:
			GameEvents.bus().message.emit(all_lit_message)
