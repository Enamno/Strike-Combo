## Datos de UNA habilidad (activa o pasiva). Un archivo .tres por habilidad en data/abilities/.
##
## - Todas están siempre desbloqueadas; el jugador equipa 4 activas (teclas 1-4) y 1 pasiva.
## - Cada habilidad define su propio costo (stamina, maná, vida, postura o nada).
## - El enfriamiento y el tiempo de emisión se reducen con Inteligencia (StatFormulas.diminish).
## - Durante la emisión el personaje se mueve lento; un retroceso o aturdimiento la interrumpe.
## - Sale hacia donde mira el personaje (sin fijar objetivo).
## - Balance: cada activa declara sus componentes (% de 1 golpe) y el inspector muestra
##   su eficiencia, que debe quedar ≈ 1 (fórmula en AbilityBalance).
@tool
class_name AbilityData
extends Resource

enum Kind { ACTIVE, PASSIVE }
enum CostResource { NONE, STAMINA, MANA, HEALTH, POSTURE }

@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
## Atributo al que pertenece (solo para organizar y mostrar).
@export_enum("strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma") var attribute := "strength"
@export var kind := Kind.ACTIVE

@export_group("Costo")
@export var cost_resource := CostResource.NONE
@export var cost_amount := 0.0
## Segundo costo opcional (p. ej. stamina + maná). Para el balance cuenta la suma.
@export var extra_cost_resource := CostResource.NONE
@export var extra_cost_amount := 0.0


## Costos a pagar: [[recurso, cantidad], ...] (sin los vacíos).
func get_costs() -> Array:
	var costs := []
	for pair in [[cost_resource, cost_amount], [extra_cost_resource, extra_cost_amount]]:
		if pair[0] != CostResource.NONE and pair[1] > 0.0:
			costs.append(pair)
	return costs


func total_cost() -> float:
	var total := 0.0
	for pair in get_costs():
		total += pair[1]
	return total

@export_group("Tiempos (segundos, antes de reducciones)")
@export var cooldown := 0.0
@export var cast_time := 0.0
## Velocidad de movimiento durante la emisión (fracción de la normal).
@export_range(0.0, 1.0) var cast_move_multiplier := 0.4

@export_group("Requisitos")
## Categorías de arma que permiten usarla (en cualquier mano). Vacío = cualquiera.
@export var required_categories: Array[HandItemData.Category] = []

@export_group("Balance (% de 1 golpe básico)")
@export var target := AbilityBalance.Target.UNDIRECTED
@export var offense_percent := 0.0     ## Ofensiva: 100% = 10 de daño
@export var defense_percent := 0.0     ## Defensiva: 100% = 10 de daño bloqueado
@export var utility_percent := 0.0     ## Utilidad: 100% = 10 HP curados
@export var control_percent := 0.0     ## Control: 100% = 1 s de aturdimiento
@export var mobility_percent := 0.0    ## Movilidad: 100% = 4 m
@export var other_percent := 0.0       ## Otros efectos valorados a mano (p. ej. ignorar armadura)


# --- Descripción con valores escalados ---------------------------------------------
# En `description` se escribe {clave} (p. ej. {daño}). Al mostrarla se reemplaza por el valor
# real según las estadísticas del personaje, en naranja; al pasar el mouse se ve el % y la
# estadística de la que sale (lo dibuja ScaledTextLabel).

const SCALED_COLOR := "#ff9933"


## Valores que escalan con estadísticas: clave -> [valor, %, nombre de la estadística].
## Cada subclase agrega los suyos.
func get_scaled_values(_stats: StatsComponent, _weapon_bonus: float) -> Dictionary:
	return {}


## Descripción en BBCode con los {marcadores} reemplazados.
func describe(stats: StatsComponent, weapon_bonus: float) -> String:
	var text := description
	var values := get_scaled_values(stats, weapon_bonus)
	for key in values:
		var v: Array = values[key]
		text = text.replace("{%s}" % key, '[hint="%s%%|%s"][color=%s]%s[/color][/hint]' % [
			_number(v[1]), v[2], SCALED_COLOR, _number(v[0])])
	return text


static func _number(value: float) -> String:
	var rounded := snappedf(value, 0.1)
	return str(int(rounded)) if is_equal_approx(rounded, roundf(rounded)) else "%.1f" % rounded


func total_percent() -> float:
	return offense_percent + defense_percent + utility_percent + control_percent + mobility_percent + other_percent


## Eficiencia (debe ser ≈ 1). Ver AbilityBalance.
func efficiency() -> float:
	return AbilityBalance.efficiency(total_percent(), target, total_cost(), cooldown, cast_time)


# Inspector: eficiencia calculada, solo lectura, al final del grupo Balance.
func _get_property_list() -> Array[Dictionary]:
	if is_passive():
		return []
	return [{"name": "eficiencia", "type": TYPE_FLOAT,
		"usage": PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY}]


func _get(property: StringName) -> Variant:
	if property == &"eficiencia":
		return snappedf(efficiency(), 0.01)
	return null


## Efecto de la habilidad al terminar la emisión. Cada habilidad es una subclase
## (src/abilities/<atributo>/) que sobrescribe este método. Sale hacia caster.get_attack_direction().
func activate(_caster: Character) -> void:
	pass


func is_passive() -> bool:
	return kind == Kind.PASSIVE


## Enfriamiento real según la reducción de enfriamiento (Inteligencia).
func get_cooldown(attributes: Attributes) -> float:
	return StatFormulas.diminish(cooldown, attributes.cooldown_reduction())


## Tiempo de emisión real según la velocidad de emisión (Inteligencia).
func get_cast_time(attributes: Attributes) -> float:
	return StatFormulas.diminish(cast_time, attributes.cast_speed())


## true si alguna de las categorías en las manos cumple el requisito.
func allows_categories(in_hands: Array) -> bool:
	if required_categories.is_empty():
		return true
	for category in in_hands:
		if category in required_categories:
			return true
	return false
