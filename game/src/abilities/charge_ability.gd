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
## false = solo se mueve (Paso sombrío): no golpea ni se detiene en los enemigos.
@export var hits_on_contact := true
## Se mueve hacia atrás sin girarse (Salto atrás y corte).
@export var backwards := false
## Golpe que sale ANTES de moverse (Salto atrás y corte: corta y luego salta).
## Su offense_percent debe coincidir con el de esta habilidad (que es el que cuenta para el balance).
@export var pre_strike: AreaAbility


## Metros que recorre según la velocidad de movimiento (Destreza).
func get_distance(attributes: Attributes) -> float:
	return attributes.move_speed() * 0.1 * mobility_percent / 100.0


func damage_scale() -> float:
	return offense_percent / 100.0


func get_scaled_values(stats: StatsComponent, weapon_bonus: float) -> Dictionary:
	var values := {"distancia": [get_distance(stats.attributes), mobility_percent, "velocidad de movimiento × 0,1 m"]}
	if pre_strike:
		values.merge(pre_strike.get_scaled_values(stats, weapon_bonus))
	elif hits_on_contact:
		values["daño"] = [stats.get_attack_power(weapon_bonus) * damage_scale(), offense_percent, "daño físico"]
	return values


func activate(caster: Character) -> void:
	if pre_strike:
		pre_strike.activate(caster)
	caster.state_machine.transition_to(&"Charge", {"ability": self})


## Golpe al chocar (lo llama ChargeState).
func hit(caster: Character, target: Hurtbox) -> void:
	var info := caster.stats.roll_damage(null, caster.get_weapon_bonus())
	info.amount *= damage_scale()
	info.force_flinch = force_flinch
	target.receive_hit(info, caster)
