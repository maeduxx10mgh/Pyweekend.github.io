## Pantalla final del Nivel 1. Enter o clic para jugar de nuevo.
extends CanvasLayer

const NIVEL_1 := "res://scenes/nivel1_entrada.tscn"


func _ready() -> void:
	# Al llegar aquí se borra el progreso: la próxima vez el diablito vuelve a estar dormido.
	GameState.new_game()

	var fondo := ColorRect.new()
	fondo.color = Color(0.05, 0.04, 0.05)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var texto := Label.new()
	texto.text = "Fin del Nivel 1\n\nEl diablito dormido cayó y la puerta de la iglesia se abrió.\nLa leyenda de Cantuña continúa...\n\n[ Enter ]  Jugar de nuevo"
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("font_size", 24)
	add_child(texto)
	texto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_input(event: InputEvent) -> void:
	var pulsado: bool = event.is_action_pressed("ui_accept") \
		or (event is InputEventMouseButton and event.pressed)
	if pulsado:
		GameState.new_game()
		get_tree().change_scene_to_file(NIVEL_1)
