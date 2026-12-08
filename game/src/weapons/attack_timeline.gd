## Lleva el tiempo de un golpe y dice en qué fase está.
## Es lógica pura (sin nodos) para poder testearla.
class_name AttackTimeline
extends RefCounted

enum Phase { STARTUP, ACTIVE, RECOVERY, FINISHED }

var attack: AttackData
var elapsed := 0.0
var phase := Phase.STARTUP


func _init(attack_data: AttackData) -> void:
	attack = attack_data


func advance(delta: float) -> void:
	elapsed += delta
	phase = _phase_at(elapsed)


func is_finished() -> bool:
	return phase == Phase.FINISHED


## Dentro de la ventana de combo: se puede encadenar el siguiente golpe.
func is_in_combo_window() -> bool:
	return phase == Phase.RECOVERY and _time_in_recovery() <= attack.combo_window


## El input de ataque se guarda desde la fase activa hasta que cierra la ventana.
## Presionar durante el startup se ignora: castiga el "spam" de botones.
func accepts_buffered_input() -> bool:
	return phase == Phase.ACTIVE or is_in_combo_window()


## La recuperación solo se puede cancelar esquivando.
func can_cancel_into_dodge() -> bool:
	return phase == Phase.RECOVERY


func _time_in_recovery() -> float:
	return elapsed - attack.startup_time - attack.active_time


func _phase_at(time: float) -> Phase:
	if time < attack.startup_time:
		return Phase.STARTUP
	if time < attack.startup_time + attack.active_time:
		return Phase.ACTIVE
	if time < attack.get_total_time():
		return Phase.RECOVERY
	return Phase.FINISHED
