## Ejecutor: más daño (golpes y habilidades) contra objetivos vulnerables (sin postura)
## o con poca vida.
@tool
class_name ExecutionerPassive
extends PassiveAbility

@export var damage_percent := 30.0
@export_range(0.0, 1.0) var low_health_ratio := 0.3


func modify_outgoing(info: DamageInfo, _attacker: Character, target: Node) -> void:
	var character := target as Character
	if character and (character.is_vulnerable or character.stats.health.get_ratio() < low_health_ratio):
		info.amount *= 1.0 + damage_percent / 100.0
