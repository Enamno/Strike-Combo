## Impulso: cada golpe seguido del combo hace más daño que el anterior
## (1.º +0%, 2.º +10%, 3.º +20%...).
@tool
class_name MomentumPassive
extends PassiveAbility

@export var percent_per_hit := 10.0


func modify_outgoing(info: DamageInfo, attacker: Character, _target: Node) -> void:
	var attack := attacker.state_machine.current_state as AttackState
	if info.attack and attack:
		info.amount *= 1.0 + percent_per_hit * attack.get_step_index() / 100.0
