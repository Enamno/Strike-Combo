## Carga hacia adelante (Embestida): el personaje avanza rápido hacia donde apunta y
## golpea al PRIMER enemigo que toca, con retroceso; la carga termina ahí.
## El movimiento lo hace el estado Charge (ChargeState); esta clase guarda los números.
##
## Distancia = movilidad: mobility_percent de (velocidad de movimiento × 0,1 m)
##   → 100% con 0 puntos (40) = 4 m.
## Daño = offense_percent del ataque base físico (como AreaAbility).
@tool
class_name ChargeAbility
extends AbilityData

@export_group("Carga")
@export var speed := 12.0          ## m/s durante la carga
@export var hit_radius := 0.9      ## Radio con que detecta al primer enemigo
@export var force_flinch := true


## Metros que recorre según la velocidad de movimiento (Destreza).
func get_distance(attributes: Attributes) -> float:
	return attributes.move_speed() * 0.1 * mobility_percent / 100.0


func damage_scale() -> float:
	return offense_percent / 100.0


func get_scaled_values(stats: StatsComponent, weapon_bonus: float) -> Dictionary:
	return {
		"daño": [stats.get_attack_power(weapon_bonus) * damage_scale(), offense_percent, "daño físico"],
		"distancia": [get_distance(stats.attributes), mobility_percent, "velocidad de movimiento × 0,1 m"],
	}


func activate(caster: Character) -> void:
	caster.state_machine.transition_to(&"Charge", {"ability": self})


## Golpe al chocar (lo llama ChargeState).
func hit(caster: Character, target: Hurtbox) -> void:
	var info := caster.stats.roll_damage(null, caster.get_weapon_bonus())
	info.amount *= damage_scale()
	info.force_flinch = force_flinch
	target.receive_hit(info, caster)
