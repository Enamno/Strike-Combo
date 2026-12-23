## Esquiva: impulso rápido con frames de invencibilidad (i-frames) y una breve recuperación.
## Con dirección -> se desplaza hacia ella sin girar. Sin dirección -> paso atrás.
class_name DodgeState
extends CharacterState

var _elapsed := 0.0
var _direction := Vector3.ZERO


func enter(msg: Dictionary = {}) -> void:
	character.stats.pay_stamina(character.get_dodge_cost() + msg.get("extra_cost", 0.0))
	_elapsed = 0.0

	# El cuerpo no gira: se esquiva de lado, atrás o adelante manteniendo la mirada.
	_direction = character.get_move_direction()
	if _direction == Vector3.ZERO:
		_direction = -character.get_facing_direction()
	character.body.model.play_roll(character.visual.global_basis.inverse() * _direction, character.dodge_duration + character.dodge_recovery)


func exit() -> void:
	character.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	_elapsed += delta
	character.hurtbox.invulnerable = _is_in_iframes()

	if _elapsed < character.dodge_duration:
		var speed := character.dodge_speed * (1.0 - 0.5 * _elapsed / character.dodge_duration)  # frena al final
		character.velocity.x = _direction.x * speed
		character.velocity.z = _direction.z * speed
	else:
		character.accelerate_towards(Vector3.ZERO, 0.0, delta)

	character.apply_gravity(delta)
	character.move_and_slide()

	if _elapsed >= character.dodge_duration + character.dodge_recovery:
		state_machine.transition_to(character.idle_state)


func _is_in_iframes() -> bool:
	return _elapsed >= character.iframe_start and _elapsed < character.iframe_start + character.iframe_duration
