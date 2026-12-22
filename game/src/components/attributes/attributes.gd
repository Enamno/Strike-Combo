## Los 6 atributos de un personaje y las 24 estadísticas que se derivan de ellos.
## Un .tres por personaje o tipo de enemigo (ej. data/attributes/player_attributes.tres).
##
## Puntos (cada nivel da POINTS_PER_LEVEL = 4):
##  - Atributo: se sube de 4 en 4 (0..80), porque cada punto de atributo sube sus
##    4 estadísticas a la vez. 4 puntos de atributo = +1 en cada una de sus 4 estadísticas.
##  - Estadística suelta: se sube de 1 en 1 (0..20) y solo afecta a esa estadística.
##  - Cada estadística usa: atributo / 4 + sus puntos sueltos, con tope MAX_STAT_POINTS (20).
##    Ninguna pasa de 20: si una estadística ya está al máximo, su atributo no puede subir más.
## Todas las fórmulas son lineales: base + puntos × aumento.
##
## @tool: en el inspector cada atributo muestra sus puntos, los puntos de sus 4 estadísticas
## (editables; incluyen lo que aporta el atributo, que es el mínimo) y las estadísticas
## calculadas (solo lectura).
@tool
class_name Attributes
extends Resource

const MAX_STAT_POINTS := 20                         ## Tope de puntos de una estadística
const STATS_PER_ATTRIBUTE := 4
const MAX_ATTRIBUTE_POINTS := MAX_STAT_POINTS * STATS_PER_ATTRIBUTE   ## 80
const POINTS_PER_LEVEL := 4
const MAX_CRIT_CHANCE := 0.5
const ATTACK_SPEED_BASE := 10.0   ## Velocidad de ataque que equivale a 1,0x
const MOVE_SPEED_BASE := 40.0     ## Velocidad de movimiento que equivale a 1,0x

## Puntos de atributo (0..80, múltiplos de 4).
@export_storage var strength := 0:       ## Fuerza
	set(value): strength = _limit_attribute(&"strength", value); _refresh()
@export_storage var dexterity := 0:      ## Destreza
	set(value): dexterity = _limit_attribute(&"dexterity", value); _refresh()
@export_storage var constitution := 0:   ## Constitución
	set(value): constitution = _limit_attribute(&"constitution", value); _refresh()
@export_storage var intelligence := 0:   ## Inteligencia
	set(value): intelligence = _limit_attribute(&"intelligence", value); _refresh()
@export_storage var wisdom := 0:         ## Sabiduría
	set(value): wisdom = _limit_attribute(&"wisdom", value); _refresh()
@export_storage var charisma := 0:       ## Carisma
	set(value): charisma = _limit_attribute(&"charisma", value); _refresh()

## Puntos sueltos por estadística: nombre del método -> puntos (0..20).
@export_storage var stat_points := {}

## Puntos del equipo puesto (arma + armadura), sumados: nombre del método -> puntos (pueden ser
## negativos). No se guardan; los asigna StatsComponent.set_equipment_points. No tienen tope de 20.
var equipment_points := {}

## [atributo, grupo, prefijo, [[nombre visible, método, base, aumento por punto, escala], ...]]
## Escala 100 = mostrar en %.
const _TABLE := [
	[&"strength", "Fuerza", "fue_", [
		["daño_físico", &"physical_damage", 10.0, 1.0, 1.0],
		["armadura_física", &"physical_armor", 10.0, 1.0, 1.0],
		["penetración_física", &"physical_penetration", 0.0, 1.0, 1.0],
		["daño_crítico_x", &"crit_damage", 1.5, 0.025, 1.0]]],
	[&"dexterity", "Destreza", "des_", [
		["velocidad_ataque", &"attack_speed", 10.0, 1.0, 1.0],
		["velocidad_movimiento", &"move_speed", 40.0, 1.0, 1.0],
		["prob_crítico_%", &"crit_chance", 0.0, 0.025, 100.0],
		["evasión_metros", &"evade_distance", 2.5, 0.1, 1.0]]],
	[&"constitution", "Constitución", "con_", [
		["salud", &"max_health", 100.0, 10.0, 1.0],
		["postura", &"max_posture", 20.0, 2.0, 1.0],
		["regeneración_vida_s", &"health_regen", 1.0, 0.1, 1.0],
		["resistencia", &"max_stamina", 100.0, 10.0, 1.0]]],
	[&"intelligence", "Inteligencia", "int_", [
		["daño_mágico", &"magic_damage", 10.0, 1.0, 1.0],
		["penetración_mágica", &"magic_penetration", 0.0, 1.0, 1.0],
		["reducción_enfriamiento", &"cooldown_reduction", 0.0, 5.0, 1.0],
		["tiempo_emisión", &"cast_speed", 0.0, 5.0, 1.0]]],
	[&"wisdom", "Sabiduría", "sab_", [
		["maná", &"max_mana", 100.0, 10.0, 1.0],
		["regeneración_maná_s", &"mana_regen", 1.0, 0.1, 1.0],
		["defensa_mágica", &"magic_defense", 10.0, 1.0, 1.0],
		["tenacidad", &"tenacity", 0.0, 5.0, 1.0]]],
	[&"charisma", "Carisma", "car_", [
		["amabilidad", &"kindness", 10.0, 1.0, 1.0],
		["rencor", &"spite", 10.0, 1.0, 1.0],
		["valor_postura_s", &"posture_regen", 6.0, 0.6, 1.0],
		["esperanza_stamina_s", &"stamina_regen", 35.0, 3.5, 1.0]]],
]

## método -> [atributo, base, aumento]. Se arma una vez a partir de _TABLE.
static var _defs := {}


## Ajusta los puntos de atributo: múltiplo de 4 y sin que ninguna de sus estadísticas
## pase de 20 (si una ya tiene puntos sueltos, el atributo no puede subir tanto).
func _limit_attribute(attribute: StringName, value: int) -> int:
	var stepped := clampi(value - value % STATS_PER_ATTRIBUTE, 0, MAX_ATTRIBUTE_POINTS)
	return mini(stepped, max_attribute_points(attribute))


## Máximo que puede tener el atributo según los puntos sueltos de sus estadísticas.
func max_attribute_points(attribute: StringName) -> int:
	var most_loose := 0
	for stat in _get_defs():
		if _get_defs()[stat][0] == attribute:
			most_loose = maxi(most_loose, get_stat_points(stat))
	return (MAX_STAT_POINTS - most_loose) * STATS_PER_ATTRIBUTE


## Para la interfaz: [[atributo, nombre visible, [[nombre visible, método, escala], ...]], ...].
## Los nombres salen de la tabla: "daño_crítico_x" -> "Daño crítico (x)".
static func layout() -> Array:
	var rows := []
	for row in _TABLE:
		var stats := []
		for stat in row[3]:
			stats.append([_pretty(stat[0]), stat[1], stat[4]])
		rows.append([row[0], row[1], stats])
	return rows


## Los 4 stats (nombres de método) de un atributo, p. ej. &"strength" -> [&"physical_damage", ...].
static func stats_of(attribute: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for row in _TABLE:
		if row[0] == attribute:
			for stat in row[3]:
				result.append(stat[1])
	return result


static func _pretty(raw: String) -> String:
	var units := {"_%": " (%)", "_x": " (x)", "_s": " (/s)", "_metros": " (m)"}
	var suffix := ""
	for unit in units:
		if raw.ends_with(unit):
			raw = raw.trim_suffix(unit)
			suffix = units[unit]
			break
	var text := raw.replace("_", " ")
	return text.substr(0, 1).to_upper() + text.substr(1) + suffix


static func _get_defs() -> Dictionary:
	if _defs.is_empty():
		for row in _TABLE:
			for stat in row[3]:
				_defs[stat[1]] = [row[0], stat[2], stat[3]]
	return _defs


# --- Puntos ----------------------------------------------------------------------

func get_stat_points(stat: StringName) -> int:
	return stat_points.get(stat, 0)


## Puntos sueltos de una estadística: 0..(20 − lo que ya aporta su atributo).
func set_stat_points(stat: StringName, value: int) -> void:
	assert(_get_defs().has(stat), "Estadística desconocida: %s" % stat)
	value = clampi(value, 0, MAX_STAT_POINTS - _from_attribute(stat))
	if value == 0:
		stat_points.erase(stat)
	else:
		stat_points[stat] = value
	_refresh()


## Puntos que le aporta su atributo (atributo / 4).
func _from_attribute(stat: StringName) -> int:
	var attribute_points: int = get(_get_defs()[stat][0])
	return attribute_points / STATS_PER_ATTRIBUTE


## Puntos que usa la estadística: atributo / 4 + sueltos, con tope 20.
func effective_points(stat: StringName) -> int:
	return mini(_from_attribute(stat) + get_stat_points(stat), MAX_STAT_POINTS)


## Puntos gastados en total (atributos cuentan los 4 que valen + sueltos).
func total_points() -> int:
	var total := strength + dexterity + constitution + intelligence + wisdom + charisma
	for value in stat_points.values():
		total += value
	return total


## Valor de la estadística: base + puntos × aumento; luego el equipo, con la fórmula simétrica
## (cada punto de equipo vale lo mismo que un punto de nivel).
func _stat(stat: StringName) -> float:
	var def: Array = _get_defs()[stat]
	var value: float = def[1] + def[2] * effective_points(stat)
	return StatFormulas.equipment(value, def[2] * equipment_points.get(stat, 0))


# --- Fuerza ---
func physical_damage() -> float: return _stat(&"physical_damage")
func physical_armor() -> float: return _stat(&"physical_armor")
func physical_penetration() -> float: return _stat(&"physical_penetration")
func crit_damage() -> float: return _stat(&"crit_damage")                ## Multiplicador

# --- Destreza ---
func attack_speed() -> float: return _stat(&"attack_speed")              ## Entero 10..30 (escala habilidades)
func move_speed() -> float: return _stat(&"move_speed")                  ## Entero 40..60 (escala movilidad)
func attack_speed_multiplier() -> float: return attack_speed() / ATTACK_SPEED_BASE  ## Tiempos ÷ esto
func move_speed_multiplier() -> float: return move_speed() / MOVE_SPEED_BASE        ## Caminar y correr
func crit_chance() -> float: return minf(_stat(&"crit_chance"), MAX_CRIT_CHANCE)
func evade_distance() -> float: return _stat(&"evade_distance")          ## Metros

# --- Constitución ---
func max_health() -> float: return _stat(&"max_health")
func max_posture() -> float: return _stat(&"max_posture")
func health_regen() -> float: return _stat(&"health_regen")              ## HP/s, solo fuera de combate
func max_stamina() -> float: return _stat(&"max_stamina")

# --- Inteligencia ---
func magic_damage() -> float: return _stat(&"magic_damage")
func magic_penetration() -> float: return _stat(&"magic_penetration")
func cooldown_reduction() -> float: return _stat(&"cooldown_reduction")  ## Valor R (ver StatFormulas.diminish)
func cast_speed() -> float: return _stat(&"cast_speed")                  ## Valor R (ver StatFormulas.diminish)

# --- Sabiduría ---
func max_mana() -> float: return _stat(&"max_mana")
func mana_regen() -> float: return _stat(&"mana_regen")                  ## Maná/s, solo fuera de combate
func magic_defense() -> float: return _stat(&"magic_defense")
func tenacity() -> float: return _stat(&"tenacity")                      ## Valor R; no afecta al retroceso

# --- Carisma ---
func kindness() -> float: return _stat(&"kindness")                      ## Amabilidad: potencia de mejoras
func spite() -> float: return _stat(&"spite")                            ## Rencor: potencia de debilitaciones
func posture_regen() -> float: return _stat(&"posture_regen")            ## Valor: postura/s
func stamina_regen() -> float: return _stat(&"stamina_regen")            ## Esperanza: stamina/s


# --- Inspector -------------------------------------------------------------------
# Por atributo:  <prefijo>puntos             (editable, de 4 en 4)
#                <prefijo>pts_<estadística>  (editable, de 1 en 1)
#                <prefijo>calc_<estadística> (solo lectura)

const _READ_ONLY := PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY


func _get_property_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = [
		{"name": "puntos_gastados", "type": TYPE_INT, "usage": _READ_ONLY},
		{"name": "nivel_equivalente", "type": TYPE_INT, "usage": _READ_ONLY},
	]
	for row in _TABLE:
		var prefix: String = row[2]
		list.append({"name": row[1], "type": TYPE_NIL, "usage": PROPERTY_USAGE_GROUP, "hint_string": prefix})
		list.append({"name": prefix + "puntos", "type": TYPE_INT, "usage": PROPERTY_USAGE_EDITOR,
			"hint": PROPERTY_HINT_RANGE, "hint_string": "0,%d,%d" % [MAX_ATTRIBUTE_POINTS, STATS_PER_ATTRIBUTE]})
		list.append({"name": "Puntos por estadística", "type": TYPE_NIL, "usage": PROPERTY_USAGE_SUBGROUP, "hint_string": prefix + "pts_"})
		for stat in row[3]:
			list.append({"name": prefix + "pts_" + stat[0], "type": TYPE_INT, "usage": PROPERTY_USAGE_EDITOR,
				"hint": PROPERTY_HINT_RANGE, "hint_string": "0,%d,1" % MAX_STAT_POINTS})
		list.append({"name": "Calculadas", "type": TYPE_NIL, "usage": PROPERTY_USAGE_SUBGROUP, "hint_string": prefix + "calc_"})
		for stat in row[3]:
			list.append({"name": prefix + "calc_" + stat[0], "type": TYPE_FLOAT, "usage": _READ_ONLY})
	return list


## Busca a qué fila/estadística corresponde una propiedad del inspector.
## Devuelve [atributo, "puntos"|"pts"|"calc", fila de estadística o null] o [].
func _resolve(property: StringName) -> Array:
	var name := String(property)
	for row in _TABLE:
		var prefix: String = row[2]
		if not name.begins_with(prefix):
			continue
		if name == prefix + "puntos":
			return [row[0], "puntos", null]
		for stat in row[3]:
			if name == prefix + "pts_" + stat[0]:
				return [row[0], "pts", stat]
			if name == prefix + "calc_" + stat[0]:
				return [row[0], "calc", stat]
	return []


func _get(property: StringName) -> Variant:
	if property == &"puntos_gastados":
		return total_points()
	if property == &"nivel_equivalente":
		return ceili(total_points() / float(POINTS_PER_LEVEL))
	var found := _resolve(property)
	if found.is_empty():
		return null
	match found[1]:
		"puntos":
			return get(found[0])
		"pts":   # muestra el total: lo del atributo + los sueltos
			return effective_points(found[2][1])
		_:
			return snappedf(call(found[2][1]) * found[2][4], 0.001)


func _set(property: StringName, value: Variant) -> bool:
	var found := _resolve(property)
	if found.is_empty() or found[1] == "calc":
		return false
	if found[1] == "puntos":
		set(found[0], value)
	else:   # se edita el total; los sueltos son lo que excede al atributo
		set_stat_points(found[2][1], int(value) - _from_attribute(found[2][1]))
	return true


func _refresh() -> void:
	emit_changed()
	if Engine.is_editor_hint():
		notify_property_list_changed()
