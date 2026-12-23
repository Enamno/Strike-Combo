## Lanzamiento de una habilidad activa. msg: { "slot": int (0-3) }
##
## - Paga el costo al empezar.
## - Durante la emisión se mueve lento (AbilityData.cast_move_multiplier) mirando hacia
##   donde apunta (cámara en el jugador).
## - Al terminar la emisión la habilidad sale (AbilityData.activate) y empieza su enfriamiento.
## - Si otro estado la interrumpe (retroceso, aturdimiento, muerte), no sale,
##   el costo se pierde y el enfriamiento empieza igual.
class_name CastState
extends CharacterState

var _slot := -1
var _ability: AbilityData
var _remaining := 0.0
var _total := 0.0
var _finished := false


func get_slot() -> int:
	return _slot


func get_ability() -> AbilityData:
	return _ability


## Avance de la emisión: 0 = recién empezada, 1 = sale.
func get_progress() -> float:
	return 1.0 if _total <= 0.0 else clampf(1.0 - _remaining / _total, 0.0, 1.0)


func enter(msg: Dictionary = {}) -> void:
	_slot = msg.get("slot", -1)
	_ability = character.abilities.get_active(_slot)
	_finished = false
	if _ability == null or not character.abilities.pay_cost(_slot):
		_finished = true   # nada que interrumpir
		state_machine.transition_to.call_deferred(character.idle_state)
		return
	_remaining = _ability.get_cast_time(character.stats.attributes)
	_total = _remaining
	character.body.model.play_cast(_total)
	character.snap_facing(character.get_attack_direction())


func exit() -> void:
	if not _finished and _ability:   # interrumpida
		character.body.model.stop_action()
		character.abilities.start_cooldown(_slot)
		character.abilities.cast_interrupted.emit(_slot, _ability)


func physics_update(delta: float) -> void:
	if _finished:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		_release()
		return

	character.apply_gravity(delta)
	if character.is_on_floor():
		var passive := character.abilities.owner_passive()
		var move := passive.casting_move_multiplier() if passive and passive.casting_move_multiplier() >= 0.0 \
				else _ability.cast_move_multiplier   # Canalizador
		var speed := character.walk_speed * character.get_speed_multiplier() * move
		character.accelerate_towards(character.get_move_direction(), speed, delta)
	character.face_direction(character.get_attack_direction(), delta)
	character.move_and_slide()


func _release() -> void:
	_finished = true
	character.body.model.play_cast_release()
	character.abilities.start_cooldown(_slot, true)
	_ability.activate(character)
	character.abilities.ability_cast.emit(_slot, _ability)
	if state_machine.current_state == self:   # algunas pasan a otro estado (Embestida → Charge)
		state_machine.transition_to(character.idle_state)
