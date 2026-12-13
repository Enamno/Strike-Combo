## Eco arcano: probabilidad de que un hechizo (habilidad con costo de maná) no entre
## en enfriamiento al salir.
@tool
class_name ArcaneEchoPassive
extends PassiveAbility

@export_range(0.0, 1.0) var chance := 0.15


func skips_cooldown(ability: AbilityData) -> bool:
	var is_spell := ability.get_costs().any(func(pair: Array) -> bool:
		return pair[0] == AbilityData.CostResource.MANA)
	return is_spell and randf() < chance
