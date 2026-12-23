## Estado libre: caminar, correr, saltar. Desde aquí se ataca, se bloquea o se esquiva.
##
## Salto comprometido: en el aire no hay control de movimiento; se conserva
## la velocidad con la que se despegó. Sí se puede atacar en el aire.
extends PlayerState


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack_light") and player.can_start_attack():
		state_machine.transition_to(&"Attack")
	elif event.is_action_pressed("dodge") and player.is_on_floor() and not player.is_rooted() \
			and player.can_afford(player.get_dodge_cost()):
		state_machine.transition_to(&"Dodge")
	elif player.is_evade_tap(event) and player.is_on_floor() and not player.is_rooted() \
			and player.can_afford(player.get_evade_cost()):
		state_machine.transition_to(&"Evade")
	else:
		for slot in AbilityComponent.SLOT_COUNT:   # teclas 1-4
			if event.is_action_pressed("ability_%d" % (slot + 1)):
				player.try_use_ability(slot)
				return


func physics_update(delta: float) -> void:
	# Bloquear se revisa aquí (no en handle_input) para que mantener el clic derecho
	# al terminar un ataque o una esquiva entre directo al bloqueo.
	if Input.is_action_pressed("block") and player.can_block():
		state_machine.transition_to(&"Block")
		return

	player.apply_gravity(delta)
	player.try_jump()

	if player.is_on_floor():
		var direction := player.get_move_direction()
		player.accelerate_towards(direction, player.get_move_speed(direction, delta), delta)
	if not player.is_air_attack_locked():
		player.face_direction(player.get_desired_facing(), delta)

	player.move_and_slide()
