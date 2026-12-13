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

@export_group("Recuperar al instante")
@export var restore_stamina := 0.0                     ## Cantidad fija (escala con Amabilidad)
@export_range(0.0, 100.0) var restore_stamina_percent := 0.0   ## % del máximo (no escala)
@export_range(0.0, 100.0) var restore_posture_percent := 0.0   ## % del máximo (no escala)


func get_scaled_values(stats: StatsComponent, _weapon_bonus: float) -> Dictionary:
	var power := stats.attributes.kindness() / 10.0
	var values := {}
	if restore_stamina > 0.0:
		values["stamina"] = [restore_stamina * power, restore_stamina * 10.0, "Amabilidad"]
	if effect == null:
		return values
	for pair in [["daño", effect.physical_damage_percent], ["daño_recibido", effect.damage_taken_percent],
			["armadura", effect.armor_percent], ["velocidad", effect.attack_speed_percent],
			["movimiento", effect.move_speed_percent], ["escudo", effect.shield],
			["curación", effect.health_per_second * effect.duration]]:
		if pair[1] != 0.0:
			# valor real, y qué % de la Amabilidad es (30 con Amabilidad 10 = 300% de Amabilidad)
			values[pair[0]] = [absf(pair[1]) * power, absf(pair[1]) * 10.0, "Amabilidad"]
	return values


func activate(caster: Character) -> void:
	var stats := caster.stats
	if effect:
		stats.effects.apply(effect, stats.attributes.kindness(), caster)
	stats.stamina.restore(restore_stamina * stats.attributes.kindness() / 10.0
			+ stats.stamina.maximum * restore_stamina_percent / 100.0)
	stats.poise.restore(stats.poise.maximum * restore_posture_percent / 100.0)
