## Muerto: cae, no recibe más golpes y reaparece tras 'respawn_delay' segundos.
class_name DeadState
extends CharacterState

var _remaining := 0.0


func enter(_msg: Dictionary = {}) -> void:
	_remaining = character.respawn_delay
	character.hurtbox.invulnerable = true
	character.hurtbox.block = null
	character.body.end_attacks()
	character.body.model.play_death()


func physics_update(delta: float) -> void:
	character.accelerate_towards(Vector3.ZERO, 0.0, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
	_remaining -= delta
	if _remaining <= 0.0:
		character.respawn()
