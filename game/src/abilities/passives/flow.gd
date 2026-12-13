## Flujo: cada evasión (Shift) da más velocidad de ataque por un momento.
@tool
class_name FlowPassive
extends PassiveAbility

@export var effect: StatusEffect


func on_evade(character: Character) -> void:
	if effect:
		character.stats.effects.apply(effect, 10.0, self)   # las pasivas no escalan
