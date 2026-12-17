## Miedo (control duro): huye del lanzador caminando durante 'duration', sin acciones
## (no ataca, bloquea, esquiva ni usa habilidades). La dirección se recalcula cada frame.
## msg: { "duration": float, "from": Node3D }
class_name FearedState
extends CharacterState

var _remaining := 0.0
var _source: Node3D


func enter(msg: Dictionary = {}) -> void:
	_remaining = msg.get("duration", 1.0)
	_source = msg.get("from") as Node3D
	character.body.play_hit(0.3)


func physics_update(delta: float) -> void:
	_remaining -= delta
	var away := -character.get_facing_direction()
	if is_instance_valid(_source):
		away = _source.global_position.direction_to(character.global_position)
		away.y = 0.0
		away = away.normalized()
	var speed := character.walk_speed * character.get_speed_multiplier()
	character.accelerate_towards(away, speed, delta)
	character.face_direction(away, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
	if _remaining <= 0.0:
		state_machine.transition_to(character.idle_state)
