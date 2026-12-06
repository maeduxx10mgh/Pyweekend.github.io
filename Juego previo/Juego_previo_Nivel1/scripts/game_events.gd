## Canal global de eventos: quien tiene algo que contar lo emite y quien quiere enterarse se conecta.
## Así los scripts no dependen unos de otros. No necesita Autoload.
##   Emitir:   GameEvents.bus().message.emit("Hola")
##   Escuchar: GameEvents.bus().message.connect(mi_funcion)
class_name GameEvents
extends RefCounted


## El Bus es un Node para que Godot lo cierre bien al salir (como objeto static fallaba con lambdas).
## El warning_ignore quita el aviso de señal nunca emitida.
class Bus extends Node:
	## Se consiguió un objeto. id = "cerbatana", "dardo_fuego"...
	@warning_ignore("unused_signal")
	signal item_added(id: String)

	## Se vació el inventario (nueva partida).
	@warning_ignore("unused_signal")
	signal inventory_cleared

	## Mensaje corto en pantalla.
	@warning_ignore("unused_signal")
	signal message(text: String)

	## Cambia la misión que se muestra ("" = ocultarla).
	@warning_ignore("unused_signal")
	signal objective_changed(text: String)


# El único Bus. Es static para que sobreviva al cambiar de escena.
static var _bus: Bus = null


## Devuelve el Bus; la primera vez lo crea y lo cuelga de la raíz.
static func bus() -> Bus:
	if not is_instance_valid(_bus):
		_bus = Bus.new()
		_bus.name = "GameEventsBus"
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			# call_deferred: la raíz puede estar ocupada cargando la escena.
			tree.root.add_child.call_deferred(_bus)
	return _bus
