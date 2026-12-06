## Datos de un enemigo de combate (Resource). Sin crear ninguno, EnemyData.new() es el Diablito Rojo.
## Los enemigos del juego están en enemy_catalog.gd.
class_name EnemyData
extends Resource

## Tipos de daño; cada enemigo puede ser débil o resistente.
enum Element { FISICO, FUEGO, SAGRADO }

@export var display_name: String = "Diablito"
@export var max_hp: int = 40

@export_group("Imagen en combate")
## Hoja de sprites. Vacío = DiablitoRojo.png.
@export var sprite_sheet: Texture2D
@export var frame_size: Vector2i = Vector2i(32, 32)   ## Tamaño de cada cuadro
## Cuadros como (columna, fila). En los diablitos: fila 1 = mira al jugador, fila 3 = muerte.
@export var idle_cells: Array[Vector2i] = []
@export var windup_cells: Array[Vector2i] = []   ## Se prepara / carga el ataque
@export var strike_cells: Array[Vector2i] = []   ## Golpea
@export var hurt_cells: Array[Vector2i] = []     ## Recibe daño
@export var death_cells: Array[Vector2i] = []    ## Animación de muerte (opcional)
@export var idle_fps: float = 5.0
@export var sprite_scale: float = 1.0            ## Multiplica su tamaño en pantalla (jefe de 64 px: 0.6)

@export_group("Ataques")
@export var attack_min: int = 4    ## Zarpazo
@export var attack_max: int = 7
@export var charge_min: int = 10   ## Embestida (se anuncia un turno antes)
@export var charge_max: int = 14

@export_group("Multiplicadores de daño (1 = normal, 2 = débil, 0.5 = resiste)")
@export var physical_multiplier: float = 1.0
@export var fire_multiplier: float = 1.0
@export var holy_multiplier: float = 2.0  ## Los diablitos odian el agua bendita


## Se rellenan en el combate desde Enemy.combat_data y pueden cambiar a mitad.
var weakness_action: String = ""       ## Acción que le hace doble daño
var color_name: String = ""            ## Si no está vacío, se muestra [Color: rojo]
var tint: Color = Color.WHITE          ## Tinte del sprite
var on_hit: Callable = Callable()      ## Se llama tras cada golpe (el jefe cambia de color)
const WEAKNESS_MULT := 2.0


func get_multiplier(element: int) -> float:
	match element:
		Element.FUEGO:
			return fire_multiplier
		Element.SAGRADO:
			return holy_multiplier
		_:
			return physical_multiplier
