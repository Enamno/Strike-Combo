## Pasiva: 1 equipada (AbilityComponent.passive), de cualquier atributo. Dan identidad al
## personaje y pueden romper reglas, así que no usan la fórmula de eficiencia de las activas.
##
## Ganchos (los llama Hurtbox.receive_hit en CADA golpe que da quien la tiene equipada;
## info.attack != null = golpe básico, null = habilidad):
##   modify_outgoing  — antes de las defensas del objetivo: cambiar daño, postura...
##   on_damage_dealt  — después: curarse, cargar recursos...
@tool
class_name PassiveAbility
extends AbilityData


func _init() -> void:
	kind = Kind.PASSIVE


func modify_outgoing(_info: DamageInfo, _attacker: Character, _target: Node) -> void:
	pass


func on_damage_dealt(_info: DamageInfo, _attacker: Character, _target: Node, _damage: float) -> void:
	pass


## Pasiva equipada de un nodo (null si no es un personaje o no tiene).
static func of(node: Node) -> PassiveAbility:
	var character := node as Character
	if character == null or character.abilities == null:
		return null
	return character.abilities.passive as PassiveAbility


## Multiplica el costo de stamina de la evasión (Pies ligeros).
func evade_cost_multiplier() -> float:
	return 1.0


## Al empezar una evasión con Shift (Flujo).
func on_evade(_character: Character) -> void:
	pass


## Fracción de la regeneración de vida que sigue en combate (Sangre caliente). 0 = nada.
func combat_health_regen_ratio() -> float:
	return 0.0


## Un golpe lo dejaría en 0 de vida: true = sobrevive con 1 (Último aliento).
func on_lethal_damage(_stats: StatsComponent) -> bool:
	return false


## Si no alcanza la stamina, ¿paga el resto con vida? (Voluntad de hierro)
func pays_stamina_with_health() -> bool:
	return false


## Postura (fracción del máximo) para dejar de estar vulnerable. < 0 = la normal del personaje.
func vulnerable_recover_ratio() -> float:
	return -1.0


## Los costos de maná se pagan con vida (Magia de sangre).
func pays_mana_with_health() -> bool:
	return false


## true = esta vez la habilidad no entra en enfriamiento (Eco arcano).
func skips_cooldown(_ability: AbilityData) -> bool:
	return false


## Velocidad de movimiento al lanzar (fracción); < 0 = la de la habilidad (Canalizador).
func casting_move_multiplier() -> float:
	return -1.0
