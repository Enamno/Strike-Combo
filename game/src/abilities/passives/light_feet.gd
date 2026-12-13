## Pies ligeros: evadir cuesta menos stamina.
@tool
class_name LightFeetPassive
extends PassiveAbility

@export_range(0.0, 1.0) var evade_cost_factor := 0.5


func evade_cost_multiplier() -> float:
	return evade_cost_factor
