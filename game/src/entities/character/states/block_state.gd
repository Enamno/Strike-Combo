## Bloqueo. Funciona con cualquier equipo; la calidad depende de lo que hay en las
## manos (EquipmentComponent.get_block_stats()). Dura mientras character.wants_block().
##
## - Camina más lento y no ataca.
## - La stamina se regenera más lento mientras bloquea.
## - Si un golpe bloqueado agota la stamina: guardia rota (ver Character).
class_name BlockState
extends CharacterState

const REGEN_SOURCE := &"block"

var _block: BlockStats


func enter(_msg: Dictionary = {}) -> void:
	_block = character.equipment.get_block_stats()
	character.hurtbox.block = _block
	character.stats.stamina.set_regen_modifier(REGEN_SOURCE, character.block_stamina_regen_multiplier)
	character.set_block_pose(true)


func exit() -> void:
	character.hurtbox.block = null
	character.stats.stamina.clear_regen_modifier(REGEN_SOURCE)
	character.set_block_pose(false)


func physics_update(delta: float) -> void:
	if not character.wants_block() or not character.can_block():
		state_machine.transition_to(character.idle_state)
		return

	var speed := character.walk_speed * _block.move_speed_multiplier * character.get_speed_multiplier()
	character.accelerate_towards(character.get_move_direction(), speed, delta)
	character.face_direction(character.get_attack_direction(), delta)   # siempre de frente al bloquear
	character.apply_gravity(delta)
	character.move_and_slide()
