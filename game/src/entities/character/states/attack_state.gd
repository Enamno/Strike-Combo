## Ejecuta la cadena de golpes (ver ComboSequence): un arma usa su combo;
## con dos armas los golpes alternan de mano; sin armas, puños.
##
## - Cada golpe cuesta stamina al empezar. Sin stamina, la cadena se corta.
## - queue_next_attack() pide el siguiente golpe: se acepta desde la fase activa
##   hasta que cierra la ventana de combo, y se ejecuta al terminar la recuperación
##   (ritmo base: 1 golpe por segundo; la Destreza lo acelera).
## - El golpe final no encadena: hay que aguantar la recuperación completa
##   o cancelarla esquivando (try_dodge_cancel, cuesta stamina extra).
##
## No lee input: el jugador (PlayerAttackState) o la IA (EnemyAttackState) deciden.
## Provocado: encadena solo (TauntedState).
class_name AttackState
extends CharacterState

## Mano del golpe actual.
var current_hand := EquipmentSlot.Slot.MAIN_HAND

var _steps: Array[Dictionary] = []
var _index := 0
var _weapon: Weapon
var _timeline: AttackTimeline
var _input_buffered := false
var _speed := 1.0   ## Velocidad de ataque (Destreza): los tiempos del golpe se dividen por esto


func enter(_msg: Dictionary = {}) -> void:
	_steps = character.get_combo_steps()
	_index = 0
	_start_step()


func exit() -> void:
	_end_current_weapon()
	character.body.end_attacks()


## Pide encadenar el siguiente golpe (se ignora durante la anticipación: anti-spam).
func queue_next_attack() -> void:
	if _timeline.accepts_buffered_input():
		_input_buffered = true


## Cancela la recuperación esquivando, si se puede pagar. Devuelve true si esquivó.
func try_dodge_cancel() -> bool:
	if not _timeline.can_cancel_into_dodge() or character.is_rooted():
		return false
	var cost := character.get_dodge_cost() + character.dodge_cancel_extra_cost
	if not character.can_afford(cost):
		return false
	state_machine.transition_to(&"Dodge", {"extra_cost": character.dodge_cancel_extra_cost})
	return true


## Índice del golpe actual dentro de la cadena (0 = primero).
func get_step_index() -> int:
	return _index


func physics_update(delta: float) -> void:
	if not is_instance_valid(_weapon):   # se desequipó a mitad del ataque
		state_machine.transition_to(character.idle_state)
		return

	if character.is_taunted():
		queue_next_attack()   # Provocación: encadena el combo mientras alcance la stamina

	var previous_phase := _timeline.phase
	_timeline.advance(delta * _speed)
	if _timeline.phase != previous_phase:
		_on_phase_changed(_timeline.phase)

	if _timeline.is_finished():
		if _input_buffered and _try_chain():   # el siguiente golpe arranca al terminar la recuperación
			return
		state_machine.transition_to(character.idle_state)
		return

	_apply_lunge(delta)


func _start_step() -> void:
	_end_current_weapon()
	var step := _steps[_index]
	current_hand = step.hand
	_weapon = character.equipment.get_weapon(current_hand)

	var attack: AttackData = step.attack
	character.stats.pay_stamina(character.get_attack_cost())   # se verificó con can_afford
	_timeline = AttackTimeline.new(attack)
	_speed = character.get_attack_speed_multiplier()
	_input_buffered = false

	character.swing_time = attack.get_total_time() / _speed
	character.suspend_in_air(character.swing_time)   # combo aéreo: encadenar golpes lo mantiene arriba
	character.snap_facing(character.get_attack_direction())
	_weapon.begin_attack(attack)
	var side := Mannequin.ArmSide.RIGHT if current_hand == EquipmentSlot.Slot.MAIN_HAND else Mannequin.ArmSide.LEFT
	character.body.play_attack(side, attack, _speed)


func _try_chain() -> bool:
	var next_index := _index + 1
	if next_index >= _steps.size():
		return false
	if not character.can_afford(character.get_attack_cost()):
		_input_buffered = false
		return false
	_index = next_index
	_start_step()
	return true


func _on_phase_changed(phase: AttackTimeline.Phase) -> void:
	match phase:
		AttackTimeline.Phase.ACTIVE:
			_weapon.set_hitbox_active(true, _current_attack())
		AttackTimeline.Phase.RECOVERY, AttackTimeline.Phase.FINISHED:
			_weapon.set_hitbox_active(false)


## En el suelo: pequeño avance durante la anticipación y el golpe (si wants_attack_lunge);
## quieto en la recuperación.
## En el aire: cada swing lo deja suspendido lo que dura el swing; al dejar de atacar cae.
func _apply_lunge(delta: float) -> void:
	if character.is_on_floor():
		var lunging := (_timeline.phase == AttackTimeline.Phase.STARTUP or _timeline.phase == AttackTimeline.Phase.ACTIVE) \
				and character.wants_attack_lunge()
		var horizontal := character.get_facing_direction() * _current_attack().lunge_speed * _speed if lunging else Vector3.ZERO
		character.velocity.x = horizontal.x
		character.velocity.z = horizontal.z
	character.apply_gravity(delta)
	character.move_and_slide()


func _end_current_weapon() -> void:
	if is_instance_valid(_weapon):
		_weapon.end_attack()


func _current_attack() -> AttackData:
	return _steps[_index].attack
