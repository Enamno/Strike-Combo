## Aplastar postura: los golpes básicos quitan más postura.
@tool
class_name CrushPosturePassive
extends PassiveAbility

@export var posture_percent := 50.0


func modify_outgoing(info: DamageInfo, _attacker: Character, _target: Node) -> void:
	if info.attack:
		info.posture_multiplier *= 1.0 + posture_percent / 100.0
