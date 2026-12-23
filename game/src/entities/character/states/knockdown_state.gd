## Derribo (control duro): cae al suelo, queda tendido 'duration' y luego se levanta
## (GET_UP_TIME). No puede actuar en todo ese tiempo; los golpes no lo sacan con retroceso.
## msg: { "duration": float } = tiempo tendido (ya incluye Rencor y tenacidad).
class_name KnockdownState
extends CharacterState

const GET_UP_TIME := 0.5    ## Lo que tarda en levantarse (fijo, sin acciones)

var _remaining := 0.0


func enter(msg: Dictionary = {}) -> void:
	var lying: float = msg.get("duration", 1.0)
	_remaining = lying + GET_UP_TIME
	character.body.model.play_knockdown(lying, GET_UP_TIME)


func physics_update(delta: float) -> void:
	_remaining -= delta
	character.accelerate_towards(Vector3.ZERO, 0.0, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
	if _remaining <= 0.0:
		state_machine.transition_to(character.idle_state)
