## Provocación (control duro): camina hacia quien lo provocó y, en rango, lo ataca
## (encadena el combo mientras le alcance la stamina: ver AttackState). Sin bloqueo,
## esquiva ni habilidades; el input del jugador se ignora.
## Mientras dure, Character.idle_state = "Taunted", así que tras atacar (o tras otro
## control) vuelve aquí. Al terminar (o si el lanzador muere) vuelve a lo normal.
class_name TauntedState
extends CharacterState

const ATTACK_RANGE := 1.9   ## Distancia para empezar a atacar


func enter(_msg: Dictionary = {}) -> void:
	pass


func physics_update(delta: float) -> void:
	if not character.is_taunted():
		state_machine.transition_to(character.idle_state)
		return
	var to_source := character.taunt_direction()
	var distance := character.global_position.distance_to(character.taunt_source.global_position)
	if distance <= ATTACK_RANGE and character.is_on_floor() and character.can_start_attack():
		if character.has_method("plan_attack"):
			character.plan_attack()   # enemigos: cuántos golpes planea (AttackState igual encadena)
		state_machine.transition_to(&"Attack")
		return
	var speed := 0.0 if distance <= ATTACK_RANGE else character.walk_speed * character.get_speed_multiplier()
	character.accelerate_towards(to_source if speed > 0.0 else Vector3.ZERO, speed, delta)
	character.face_direction(to_source, delta)
	character.apply_gravity(delta)
	character.move_and_slide()
