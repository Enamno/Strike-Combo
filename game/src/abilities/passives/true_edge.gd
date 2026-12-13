## Hoja certera: los golpes básicos ignoran más armadura (penetración extra fija).
@tool
class_name TrueEdgePassive
extends PassiveAbility

@export var extra_penetration := 5.0


func modify_outgoing(info: DamageInfo, _attacker: Character, _target: Node) -> void:
	if info.attack:
		info.penetration += extra_penetration
