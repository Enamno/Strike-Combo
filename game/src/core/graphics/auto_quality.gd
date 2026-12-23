## Decide cuándo bajar o subir la calidad para mantenerse en 60 FPS. Solo la lógica, sin
## tocar gráficos: GraphicsQuality le pasa los tiempos y aplica lo que responda.
##
## - Baja si faltan FPS y la tarjeta gráfica es la causa. Si el freno es el procesador,
##   bajar la calidad no ayuda, así que no hace nada.
## - Sube si a la tarjeta le sobra tiempo un buen rato. Cada vez que subir sale mal, espera
##   el doble antes de reintentar, para no quedar cambiando a cada rato.
class_name AutoQuality
extends RefCounted

const TARGET_FPS := 60.0
const LOW_FPS := 56.0          ## Bajo esto falta rendimiento
const GPU_BUSY_MS := 13.0      ## Sobre esto (de 16,7) la tarjeta es la que frena
const GPU_RELAXED_MS := 11.0   ## Bajo esto sobra para subir un paso
const WINDOW := 1.0            ## Segundos que se promedian en cada medición
const LOWER_AFTER := 3         ## Mediciones malas seguidas para bajar
const RAISE_AFTER := 6         ## Mediciones buenas seguidas para subir
const RAISE_AFTER_MAX := 60
const REGRET_TIME := 15.0      ## Si baja antes de esto tras subir, la subida fue un error

var _time := 0.0
var _frames := 0
var _gpu_total := 0.0
var _bad := 0
var _good := 0
var _raise_after := RAISE_AFTER
var _since_raise := INF


## Llamar una vez por cuadro. gpu_ms = 0 si no se puede medir. Devuelve -1 (bajar la
## calidad), 1 (subirla) o 0 (dejarla igual).
func update(delta: float, gpu_ms: float) -> int:
	_time += delta
	_frames += 1
	_gpu_total += gpu_ms
	_since_raise += delta
	if _time < WINDOW:
		return 0
	var fps := _frames / _time
	var gpu := _gpu_total / _frames
	_restart_window()

	var low := fps < LOW_FPS and (gpu == 0.0 or gpu > GPU_BUSY_MS)
	var relaxed := fps >= LOW_FPS and gpu > 0.0 and gpu < GPU_RELAXED_MS
	_bad = _bad + 1 if low else 0
	_good = _good + 1 if relaxed else 0
	if _bad >= LOWER_AFTER:
		if _since_raise < REGRET_TIME:
			_raise_after = mini(_raise_after * 2, RAISE_AFTER_MAX)
		_bad = 0
		return -1
	if _good >= _raise_after:
		_good = 0
		_since_raise = 0.0
		return 1
	return 0


## Descarta lo medido (tras una pausa o una carga).
func reset() -> void:
	_restart_window()
	_bad = 0
	_good = 0


func _restart_window() -> void:
	_time = 0.0
	_frames = 0
	_gpu_total = 0.0
