## Voluntad de hierro: si no alcanza la stamina, el resto se paga con vida (nunca mata).
@tool
class_name IronWillPassive
extends PassiveAbility


func pays_stamina_with_health() -> bool:
	return true
