## Oportunista: más daño al golpear por la espalda (fuera del arco frontal del objetivo).
@tool
class_name OpportunistPassive
extends PassiveAbility

@export var damage_percent := 25.0


func modify_outgoing(info: DamageInfo, attacker: Character, target: Node) -> void:
	var character := target as Character
	if character and not character.hurtbox.is_within_front_arc(attacker, character.front_arc_degrees):
		info.amount *= 1.0 + damage_percent / 100.0
