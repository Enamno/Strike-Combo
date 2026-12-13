## Inquebrantable: deja de estar vulnerable antes (con menos postura recuperada).
@tool
class_name UnbreakablePassive
extends PassiveAbility

@export_range(0.0, 1.0) var recover_ratio := 0.25


func vulnerable_recover_ratio() -> float:
	return recover_ratio
