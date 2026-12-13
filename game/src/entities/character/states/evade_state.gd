## Evasión: paso rápido hacia atrás o de lado. SIN invencibilidad (a diferencia de la
## esquiva con Ctrl): solo reposiciona. La distancia sale de la Destreza y el costo
## de stamina es proporcional a la distancia (ver Character.get_evade_cost()).
class_name EvadeState
extends CharacterState

var _elapsed := 0.0
var _velocity := Vector3.ZERO


func enter(_msg: Dictionary = {}) -> void:
	character.stats.stamina.spend(character.get_evade_cost())
	var passive := PassiveAbility.of(character)
	if passive:
		passive.on_evade(character)
	_elapsed = 0.0
	_velocity = character.get_evade_direction() * (character.get_evade_distance() / character.evade_duration)


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed < character.evade_duration:
		character.velocity.x = _velocity.x
		character.velocity.z = _velocity.z
	else:   # se detiene en seco: la distancia recorrida es exactamente la de la Destreza
		character.velocity.x = 0.0
		character.velocity.z = 0.0
	character.apply_gravity(delta)
	character.move_and_slide()
	if _elapsed >= character.evade_duration + character.evade_recovery:
		state_machine.transition_to(character.idle_state)
