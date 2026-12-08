## Estado base del enemigo: espera, persigue y ataca.
##
## - Sin jugador a la vista: se queda quieto.
## - Con poca stamina: pasa a Recover (se aleja a recuperarse).
## - Lejos: camina hacia el jugador.
## - En rango y listo: planea un combo de 1 a N golpes y ataca.
extends EnemyState


func physics_update(delta: float) -> void:
	enemy.move_intent = Vector3.ZERO

	if enemy.has_target_in_sight():
		if enemy.should_recover():
			state_machine.transition_to(&"Recover")
			return
		if enemy.distance_to_target() > enemy.attack_range:
			enemy.move_intent = enemy.direction_to_target()
		elif enemy.is_attack_ready() and enemy.is_on_floor():
			enemy.plan_attack()
			state_machine.transition_to(&"Attack")
			return

	if enemy.has_target_in_sight():
		move_facing_target(delta)
	else:
		enemy.accelerate_towards(Vector3.ZERO, 0.0, delta)
		enemy.apply_gravity(delta)
		enemy.move_and_slide()
