## Sueño (control duro): sin acciones durante 'duration'. Despierta al recibir un golpe
## (Character._on_hit_received). Cabeza y torso inclinados hacia adelante.
## msg: { "duration": float }
class_name AsleepState
extends CharacterState

const NOD_ANGLE := 25.0   ## Inclinación del cuerpo dormido (grados en X)
const NOD_TIME := 0.3

var _remaining := 0.0
var _tween: Tween


func enter(msg: Dictionary = {}) -> void:
	_remaining = msg.get("duration", 1.0)
	_tween = character.create_tween()
	_tween.tween_property(character.body, "rotation_degrees:x", NOD_ANGLE, NOD_TIME)
	DamageNumber.spawn_text(character.get_parent(), character.global_position + Vector3.UP * 2.3,
			"Zzz", Color(0.6, 0.7, 1.0))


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
