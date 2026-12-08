## Retroceso: golpeado sin postura (estado vulnerable). No puede hacer NINGUNA acción.
## Es empujado hacia atrás y se reproduce la animación de recibir el golpe.
## msg: { "duration": float, "from": Node3D (atacante, para la dirección del empuje) }
class_name FlinchState
extends CharacterState

const PUSH_TIME := 0.15   ## El empuje ocurre al inicio del retroceso

var _remaining := 0.0
var _elapsed := 0.0
var _push_velocity := Vector3.ZERO


func enter(msg: Dictionary = {}) -> void:
	_remaining = msg.get("duration", character.flinch_duration)
	_elapsed = 0.0
	var away := -character.get_facing_direction()
	var source := msg.get("from") as Node3D
	if source:
		away = source.global_position.direction_to(character.global_position)
		away.y = 0.0
		away = away.normalized()
	_push_velocity = away * (character.flinch_knockback / PUSH_TIME)
	character.body.play_hit(_remaining)


func physics_update(delta: float) -> void:
	_elapsed += delta
	_remaining -= delta
	if _elapsed < PUSH_TIME:
		character.velocity.x = _push_velocity.x
		character.velocity.z = _push_velocity.z
	else:
		character.accelerate_towards(Vector3.ZERO, 0.0, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
	if _remaining <= 0.0:
		state_machine.transition_to(character.idle_state)
