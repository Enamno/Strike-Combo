## Derribo (control duro): cae al suelo, queda tendido 'duration' y luego se levanta
## (GET_UP_TIME). No puede actuar en todo ese tiempo; los golpes no lo sacan con retroceso.
## msg: { "duration": float } = tiempo tendido (ya incluye Rencor y tenacidad).
class_name KnockdownState
extends CharacterState

const FALL_TIME := 0.25     ## Lo que tarda en caer
const GET_UP_TIME := 0.5    ## Lo que tarda en levantarse (fijo, sin acciones)
const LYING_ANGLE := -90.0  ## Inclinación del cuerpo tendido (grados en X)

var _remaining := 0.0
var _tween: Tween


func enter(msg: Dictionary = {}) -> void:
	var lying: float = msg.get("duration", 1.0)
	_remaining = lying + GET_UP_TIME
	_tween = character.create_tween()
	_tween.tween_property(character.body, "rotation_degrees:x", LYING_ANGLE, FALL_TIME)
	_tween.tween_interval(maxf(0.0, lying - FALL_TIME))
	_tween.tween_property(character.body, "rotation_degrees:x", 0.0, GET_UP_TIME)


func exit() -> void:
	if _tween:
		_tween.kill()
	character.body.rotation_degrees.x = 0.0


func physics_update(delta: float) -> void:
	_remaining -= delta
	character.accelerate_towards(Vector3.ZERO, 0.0, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
	if _remaining <= 0.0:
		state_machine.transition_to(character.idle_state)
