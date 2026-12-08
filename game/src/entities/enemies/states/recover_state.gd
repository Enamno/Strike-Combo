## Recuperar stamina: se aleja hasta 'keep_distance' rodeando al jugador (strafe),
## sin atacar, hasta tener 'resume_above_stamina'. Es la ventana para presionarlo.
extends EnemyState

const STRAFE_WEIGHT := 0.7

var _strafe_sign := 1.0


func enter(_msg: Dictionary = {}) -> void:
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0


func physics_update(delta: float) -> void:
	if not enemy.has_target_in_sight():
		state_machine.transition_to(&"Chase")
		return
	if not enemy.stats.stamina.is_exhausted and enemy.get_stamina_ratio() >= enemy.resume_above_stamina:
		state_machine.transition_to(&"Chase")
		return

	var to_target := enemy.direction_to_target()
	var side := to_target.cross(Vector3.UP) * _strafe_sign   # perpendicular: rodear
	var away := -to_target if enemy.distance_to_target() < enemy.keep_distance else Vector3.ZERO
	enemy.move_intent = (away + side * STRAFE_WEIGHT).normalized()
	move_facing_target(delta)
