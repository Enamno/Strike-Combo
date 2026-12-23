## Aturdido: no puede actuar durante un momento.
## Se entra por guardia rota (bloquear sin stamina) o por el control Aturdimiento
## (Character.apply_crowd_control). msg: { "duration": float }
class_name StaggerState
extends CharacterState

var _remaining := 0.0


func enter(msg: Dictionary = {}) -> void:
	_remaining = msg.get("duration", 1.0)
	character.body.model.play_stagger(_remaining)


func physics_update(delta: float) -> void:
	_remaining -= delta
	character.accelerate_towards(Vector3.ZERO, 0.0, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
	if _remaining <= 0.0:
		state_machine.transition_to(character.idle_state)
