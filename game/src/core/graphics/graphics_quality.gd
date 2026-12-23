## Calidad gráfica: aplica un escalón de STEPS al nivel actual y guarda lo elegido.
## En Automática se mueve entre escalones para mantener 60 FPS (ver AutoQuality).
## Se recorta primero el pasto, luego las sombras y al final la resolución. La distancia a la
## que se ven los enemigos nunca cambia: la calidad no debe afectar el combate.
class_name GraphicsQuality
extends Node

signal changed

enum Level { AUTO, HIGH, MEDIUM, LOW }

const LEVEL_NAMES := {
	Level.AUTO: "Automática", Level.HIGH: "Alta", Level.MEDIUM: "Media", Level.LOW: "Baja",
}
## De mejor a peor. Distancias en metros; grass_amount y resolution son fracciones.
const STEPS: Array[Dictionary] = [
	{"grass_distance": 42.0, "grass_amount": 1.0, "shadow_distance": 120.0, "relief_distance": 24.0, "contact_shadows": true, "resolution": 1.0},
	{"grass_distance": 34.0, "grass_amount": 0.8, "shadow_distance": 100.0, "relief_distance": 20.0, "contact_shadows": true, "resolution": 1.0},
	{"grass_distance": 30.0, "grass_amount": 0.65, "shadow_distance": 80.0, "relief_distance": 16.0, "contact_shadows": false, "resolution": 1.0},
	{"grass_distance": 24.0, "grass_amount": 0.5, "shadow_distance": 60.0, "relief_distance": 12.0, "contact_shadows": false, "resolution": 1.0},
	{"grass_distance": 20.0, "grass_amount": 0.4, "shadow_distance": 50.0, "relief_distance": 8.0, "contact_shadows": false, "resolution": 0.85},
	{"grass_distance": 16.0, "grass_amount": 0.3, "shadow_distance": 40.0, "relief_distance": 6.0, "contact_shadows": false, "resolution": 0.7},
]
const LEVEL_STEPS := {Level.HIGH: 0, Level.MEDIUM: 2, Level.LOW: 5}
const SETTLE_TIME := 2.0   ## Segundos sin medir tras cargar o salir de una pausa

## Archivo de preferencias (las pruebas usan otro para no pisar el del jugador).
static var settings_path := "user://graphics.cfg"

var level := Level.AUTO
var step := 0

var _auto := AutoQuality.new()
var _settle := SETTLE_TIME


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_load()
	if DisplayServer.get_name() == "headless":
		set_process(false)   # pruebas sin ventana: no hay tarjeta que medir
	_apply.call_deferred()   # cuando el nivel ya armó el pasto y las luces


func _process(delta: float) -> void:
	if level != Level.AUTO:
		return
	if get_tree().paused:
		_settle = SETTLE_TIME
		return
	if _settle > 0.0:
		_settle -= delta
		_auto.reset()
		return
	var change := _auto.update(delta, get_gpu_time())
	if change != 0:
		_set_step(clampi(step - change, 0, STEPS.size() - 1))


## Elige un nivel. Automática parte desde el escalón en que esté.
func set_level(new_level: Level) -> void:
	level = new_level
	_auto = AutoQuality.new()
	_settle = SETTLE_TIME
	step = LEVEL_STEPS.get(level, step)
	_apply()
	_save()
	changed.emit()


## Milisegundos que tarda la tarjeta gráfica en dibujar un cuadro.
func get_gpu_time() -> float:
	return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())


func _set_step(new_step: int) -> void:
	if new_step == step:
		return
	step = new_step
	_apply()
	_save()
	changed.emit()


func _apply() -> void:
	if not is_inside_tree():
		return
	var values := STEPS[step]
	get_tree().call_group(GrassField.GROUP, "set_quality", values.grass_distance, values.grass_amount)
	for light in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		light.directional_shadow_max_distance = values.shadow_distance
	RenderingServer.global_shader_parameter_set("relief_distance", values.relief_distance)
	var environment := get_viewport().find_world_3d().environment
	if environment:
		# Solo se apagan: un ambiente hecho sin sombras de contacto sigue sin ellas
		if not environment.has_meta("contact_shadows"):
			environment.set_meta("contact_shadows", environment.ssao_enabled)
		environment.ssao_enabled = values.contact_shadows and environment.get_meta("contact_shadows")
	var viewport := get_viewport()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if values.resolution < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = values.resolution


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return
	level = clampi(int(file.get_value("graphics", "level", Level.AUTO)), 0, Level.size() - 1) as Level
	var saved_step := clampi(int(file.get_value("graphics", "step", 0)), 0, STEPS.size() - 1)
	step = LEVEL_STEPS.get(level, saved_step)


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("graphics", "level", level)
	file.set_value("graphics", "step", step)
	file.save(settings_path)
