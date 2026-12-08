## Muerto: cae, no recibe más golpes y reaparece tras 'respawn_delay' segundos.
class_name DeadState
extends CharacterState

var _remaining := 0.0


func enter(_msg: Dictionary = {}) -> void:
	_remaining = character.respawn_delay
	character.hurtbox.invulnerable = true
	character.hurtbox.block = null
	character.body.end_attacks()
	# Cae hacia atrás (rota el cuerpo visual desde los pies).
	character.create_tween().tween_property(character.visual, "rotation_degrees:x", 90.0, 0.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func physics_update(delta: float) -> void:
	character.accelerate_towards(Vector3.ZERO, 0.0, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
	_remaining -= delta
	if _remaining <= 0.0:
		character.respawn()
