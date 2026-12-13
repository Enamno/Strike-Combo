## Habilidad que aplica un efecto temporal a quien la lanza (Furia, Piel de hierro,
## Rompeguardias). La potencia del efecto escala con Amabilidad (ver StatusEffect).
##
## En la descripción: {daño}, {daño_recibido} y {armadura} muestran el % real.
## El balance (grupo Balance) se pone a mano con el efecto esperado durante la duración,
## a 1 golpe/s; las desventajas restan (p. ej. Furia: 240% ofensiva − 160% recibido).
@tool
class_name BuffAbility
extends AbilityData

@export var effect: StatusEffect


func get_scaled_values(stats: StatsComponent, _weapon_bonus: float) -> Dictionary:
	if effect == null:
		return {}
	var power := stats.attributes.kindness() / 10.0
	var values := {}
	for pair in [["daño", effect.physical_damage_percent], ["daño_recibido", effect.damage_taken_percent],
			["armadura", effect.armor_percent], ["velocidad", effect.attack_speed_percent],
			["movimiento", effect.move_speed_percent]]:
		if pair[1] != 0.0:
			# % real, y qué % de la Amabilidad es (30% con Amabilidad 10 = 300% de Amabilidad)
			values[pair[0]] = [absf(pair[1]) * power, absf(pair[1]) * 10.0, "Amabilidad"]
	return values


func activate(caster: Character) -> void:
	if effect:
		caster.stats.effects.apply(effect, caster.stats.attributes.kindness(), caster)
