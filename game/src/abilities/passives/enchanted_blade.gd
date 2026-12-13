## Hoja encantada: cada golpe básico que conecta añade daño mágico extra
## (un % del daño mágico, contra la defensa mágica del objetivo).
@tool
class_name EnchantedBladePassive
extends PassiveAbility

@export var magic_percent := 30.0


func on_damage_dealt(info: DamageInfo, attacker: Character, target: Node, _damage: float) -> void:
	var character := target as Character
	if info.attack == null or character == null or character.is_dead():
		return
	var magic := attacker.stats.roll_magic_damage(magic_percent / 100.0)
	character.hurtbox.receive_hit(magic, attacker)   # sin golpe básico: no se repite
