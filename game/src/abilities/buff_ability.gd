## Habilidad que mejora a quien la lanza: aplica un efecto temporal (Furia, Piel de hierro,
## Rompeguardias, Regeneración...) y/o recupera recursos al instante (Segundo aliento,
## Pacto de sangre, Inamovible). La potencia escala con Amabilidad (ver StatusEffect).
##
## En la descripción: {daño}, {daño_recibido}, {armadura}, {velocidad}, {movimiento},
## {curación} (total en la duración), {escudo} y {stamina} muestran el valor real.
## El balance (grupo Balance) se pone a mano con el efecto esperado durante la duración,
## a 1 golpe/s; las desventajas restan (p. ej. Furia: 240% ofensiva − 160% recibido).
## Stamina recuperada: 1 = 5% (y la habilidad no debe costar stamina).
@tool
class_name BuffAbility
extends AbilityData

@export var effect: StatusEffect
## Estadística con la que escala el efecto (los valores están escritos para 10 = 0 puntos).
@export_enum("Amabilidad", "daño mágico") var power_stat := "Amabilidad"

@export_group("Recuperar al instante")
@export var restore_stamina := 0.0                     ## Cantidad fija (escala con Amabilidad)
@export_range(0.0, 100.0) var restore_stamina_percent := 0.0   ## % del máximo (no escala)
@export_range(0.0, 100.0) var restore_posture_percent := 0.0   ## % del máximo (no escala)


## Valor de la estadística de escalado (10 con 0 puntos).
func power_value(stats: StatsComponent) -> float:
	return stats.attributes.magic_damage() if power_stat == "daño mágico" else stats.attributes.kindness()


func get_scaled_values(stats: StatsComponent, _weapon_bonus: float) -> Dictionary:
	var values := {}
	if restore_stamina > 0.0:
		var kindness := stats.attributes.kindness() / 10.0
		values["stamina"] = [restore_stamina * kindness, restore_stamina * 10.0, "Amabilidad"]
	if effect == null:
		return values
	var power := power_value(stats) / 10.0
	for pair in [["daño", effect.physical_damage_percent], ["daño_mágico", effect.magic_damage_percent],
			["daño_recibido", effect.damage_taken_percent],
			["armadura", effect.armor_percent], ["velocidad", effect.attack_speed_percent],
			["movimiento", effect.move_speed_percent], ["escudo", effect.shield],
			["curación", effect.health_per_second * effect.duration]]:
		if pair[1] != 0.0:
			# valor real, y qué % de la estadística es (30 con 10 = 300%)
			values[pair[0]] = [absf(pair[1]) * power, absf(pair[1]) * 10.0, power_stat]
	return values


func activate(caster: Character) -> void:
	var stats := caster.stats
	if effect:
		stats.effects.apply(effect, power_value(stats), caster)
	stats.stamina.restore(restore_stamina * stats.attributes.kindness() / 10.0
			+ stats.stamina.maximum * restore_stamina_percent / 100.0)
	stats.poise.restore(stats.poise.maximum * restore_posture_percent / 100.0)
