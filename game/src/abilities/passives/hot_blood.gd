## Sangre caliente: la regeneración de vida sigue en combate, reducida.
@tool
class_name HotBloodPassive
extends PassiveAbility

@export_range(0.0, 1.0) var combat_ratio := 0.5


func combat_health_regen_ratio() -> float:
	return combat_ratio
