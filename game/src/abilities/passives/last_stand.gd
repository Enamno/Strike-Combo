## Último aliento: un golpe mortal deja con 1 de vida. Después queda agotado un tiempo
## (efecto 'cooldown_effect', visible en el HUD); mientras dure, no vuelve a salvar.
@tool
class_name LastStandPassive
extends PassiveAbility

@export var cooldown_effect: StatusEffect


func on_lethal_damage(stats: StatsComponent) -> bool:
	if cooldown_effect == null or stats.effects.has(cooldown_effect):
		return false
	stats.effects.apply(cooldown_effect, 10.0, self)
	return true
