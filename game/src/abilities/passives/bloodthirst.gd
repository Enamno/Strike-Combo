## Sed de sangre: los golpes básicos curan un % del daño que hacen (tras las defensas).
@tool
class_name BloodthirstPassive
extends PassiveAbility

@export var heal_percent := 10.0


func on_damage_dealt(info: DamageInfo, attacker: Character, _target: Node, damage: float) -> void:
	if info.attack and damage > 0.0:
		attacker.stats.health.restore(damage * heal_percent / 100.0)
