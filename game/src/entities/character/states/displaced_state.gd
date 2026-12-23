## Repulsión / Atracción (controles duros): desplazado en horizontal sin poder actuar.
## - Repulsión: lejos del lanzador 'distance' metros.
## - Atracción: hacia el lanzador hasta 'distance' metros, sin pasar de PULL_STOP_DISTANCE.
## El desplazamiento dura toda la 'duration' y va frenando (rápido al inicio).
## Las paredes lo detienen; la gravedad sigue actuando (puede caer por un borde).
## Los golpes recibidos no lo sacan con retroceso.
## msg: { "duration": float, "distance": float, "from": Node3D, "pull": bool }
class_name DisplacedState
extends CharacterState

const PULL_STOP_DISTANCE := 1.2   ## La atracción deja al objetivo a esta distancia del lanzador

var _remaining := 0.0
var _duration := 1.0
var _direction := Vector3.ZERO
var _start_speed := 0.0


func enter(msg: Dictionary = {}) -> void:
	_duration = maxf(0.05, msg.get("duration", 1.0))
	_remaining = _duration
	var distance: float = msg.get("distance", 0.0)
	var pull: bool = msg.get("pull", false)
	var source := msg.get("from") as Node3D
	var to_source := Vector3.ZERO
	if source:
		to_source = source.global_position - character.global_position
		to_source.y = 0.0
	if to_source.length() < 0.01:
		to_source = character.get_facing_direction()
	_direction = to_source.normalized() * (1.0 if pull else -1.0)
	if pull and source:
		distance = clampf(to_source.length() - PULL_STOP_DISTANCE, 0.0, distance)
	# Frenado lineal: recorre 'distance' en '_duration' → velocidad inicial 2d/T
	_start_speed = 2.0 * distance / _duration
	character.body.play_hit(_duration)


func physics_update(delta: float) -> void:
	_remaining -= delta
	var speed := _start_speed * maxf(0.0, _remaining / _duration)
	character.velocity.x = _direction.x * speed
	character.velocity.z = _direction.z * speed
	character.apply_gravity(delta)
	character.move_and_slide()
	if _remaining <= 0.0:
		state_machine.transition_to(character.idle_state)


func exit() -> void:
	character.body.model.stop_action()
