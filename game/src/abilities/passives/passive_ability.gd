## Pasiva: 1 equipada (AbilityComponent.passive), de cualquier atributo. Dan identidad al
## personaje y pueden romper reglas, así que no usan la fórmula de eficiencia de las activas.
##
## Ganchos (los llama Hurtbox.receive_hit en CADA golpe que da quien la tiene equipada;
## info.attack != null = golpe básico, null = habilidad):
##   modify_outgoing  — antes de las defensas del objetivo: cambiar daño, postura...
##   on_damage_dealt  — después: curarse, cargar recursos...
@tool
class_name PassiveAbility
extends AbilityData


func _init() -> void:
	kind = Kind.PASSIVE


func modify_outgoing(_info: DamageInfo, _attacker: Character, _target: Node) -> void:
	pass


func on_damage_dealt(_info: DamageInfo, _attacker: Character, _target: Node, _damage: float) -> void:
	pass


## Pasiva equipada de un nodo (null si no es un personaje o no tiene).
static func of(node: Node) -> PassiveAbility:
	var character := node as Character
	if character == null or character.abilities == null:
		return null
	return character.abilities.passive as PassiveAbility
