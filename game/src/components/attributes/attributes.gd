## Los 6 atributos de un personaje (0..20 puntos cada uno) y las 24 estadísticas
## que se derivan de ellos. Todas las fórmulas son lineales: base + puntos × aumento.
## Un .tres por personaje o tipo de enemigo (ej. data/attributes/player_attributes.tres).
##
## @tool: en el inspector de Godot, debajo de los puntos se muestran las 24
## estadísticas calculadas (solo lectura) y se actualizan al cambiar los puntos.
@tool
class_name Attributes
extends Resource

const MAX_POINTS := 20
const POINTS_PER_LEVEL := 4
const MAX_CRIT_CHANCE := 0.5

@export_range(0, MAX_POINTS) var strength := 0:       ## Fuerza
	set(value): strength = value; _refresh()
@export_range(0, MAX_POINTS) var dexterity := 0:      ## Destreza
	set(value): dexterity = value; _refresh()
@export_range(0, MAX_POINTS) var constitution := 0:   ## Constitución
	set(value): constitution = value; _refresh()
@export_range(0, MAX_POINTS) var intelligence := 0:   ## Inteligencia
	set(value): intelligence = value; _refresh()
@export_range(0, MAX_POINTS) var wisdom := 0:         ## Sabiduría
	set(value): wisdom = value; _refresh()
@export_range(0, MAX_POINTS) var charisma := 0:       ## Carisma
	set(value): charisma = value; _refresh()


static func _linear(base: float, per_point: float, points: int) -> float:
	return base + per_point * clampi(points, 0, MAX_POINTS)


# --- Fuerza ---
func physical_damage() -> float: return _linear(10.0, 1.0, strength)
func physical_armor() -> float: return _linear(10.0, 1.0, strength)
func crit_chance() -> float: return minf(_linear(0.0, 0.025, strength), MAX_CRIT_CHANCE)
func crit_damage() -> float: return _linear(1.5, 0.025, strength)          ## Multiplicador

# --- Destreza ---
func attack_speed() -> float: return _linear(1.0, 0.1, dexterity)          ## Multiplicador (tiempos ÷ esto)
func move_speed() -> float: return _linear(1.0, 0.025, dexterity)          ## Multiplicador (caminar y correr)
func physical_penetration() -> float: return _linear(0.0, 1.0, dexterity)
func evade_distance() -> float: return _linear(2.5, 0.1, dexterity)        ## Metros

# --- Constitución ---
func max_health() -> float: return _linear(100.0, 10.0, constitution)
func max_posture() -> float: return _linear(50.0, 5.0, constitution)
func health_regen() -> float: return _linear(1.0, 0.1, constitution)       ## HP/s, solo fuera de combate
func max_stamina() -> float: return _linear(100.0, 10.0, constitution)

# --- Inteligencia ---
func magic_damage() -> float: return _linear(10.0, 1.0, intelligence)
func magic_penetration() -> float: return _linear(0.0, 1.0, intelligence)
func cooldown_reduction() -> float: return _linear(0.0, 5.0, intelligence) ## Valor R (ver StatFormulas.diminish)
func cast_speed() -> float: return _linear(0.0, 5.0, intelligence)         ## Valor R (ver StatFormulas.diminish)

# --- Sabiduría ---
func max_mana() -> float: return _linear(100.0, 10.0, wisdom)
func mana_regen() -> float: return _linear(1.0, 0.1, wisdom)               ## Maná/s, solo fuera de combate
func magic_defense() -> float: return _linear(10.0, 1.0, wisdom)
func tenacity() -> float: return _linear(0.0, 5.0, wisdom)                 ## Valor R; no afecta al retroceso

# --- Carisma ---
func kindness() -> float: return _linear(10.0, 1.0, charisma)              ## Amabilidad: potencia de mejoras
func spite() -> float: return _linear(10.0, 1.0, charisma)                 ## Rencor: potencia de debilitaciones
func posture_regen() -> float: return _linear(15.0, 1.5, charisma)         ## Valor: postura/s
func stamina_regen() -> float: return _linear(35.0, 3.5, charisma)        ## Esperanza: stamina/s


func total_points() -> int:
	return strength + dexterity + constitution + intelligence + wisdom + charisma


# --- Inspector: estadísticas calculadas (solo lectura) ---------------------------

## [grupo, prefijo, [[nombre visible, método, escala], ...]]. Escala 100 = mostrar en %.
const _INSPECTOR_STATS := [
	["Fuerza", "fue_", [["daño_físico", &"physical_damage", 1.0], ["armadura_física", &"physical_armor", 1.0],
		["prob_crítico_%", &"crit_chance", 100.0], ["daño_crítico_x", &"crit_damage", 1.0]]],
	["Destreza", "des_", [["velocidad_ataque_x", &"attack_speed", 1.0], ["velocidad_movimiento_x", &"move_speed", 1.0],
		["penetración_física", &"physical_penetration", 1.0], ["evasión_metros", &"evade_distance", 1.0]]],
	["Constitución", "con_", [["salud", &"max_health", 1.0], ["postura", &"max_posture", 1.0],
		["regeneración_vida_s", &"health_regen", 1.0], ["resistencia", &"max_stamina", 1.0]]],
	["Inteligencia", "int_", [["daño_mágico", &"magic_damage", 1.0], ["penetración_mágica", &"magic_penetration", 1.0],
		["reducción_enfriamiento", &"cooldown_reduction", 1.0], ["tiempo_emisión", &"cast_speed", 1.0]]],
	["Sabiduría", "sab_", [["maná", &"max_mana", 1.0], ["regeneración_maná_s", &"mana_regen", 1.0],
		["defensa_mágica", &"magic_defense", 1.0], ["tenacidad", &"tenacity", 1.0]]],
	["Carisma", "car_", [["amabilidad", &"kindness", 1.0], ["rencor", &"spite", 1.0],
		["valor_postura_s", &"posture_regen", 1.0], ["esperanza_stamina_s", &"stamina_regen", 1.0]]],
]
const _READ_ONLY := PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY


func _get_property_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = [{"name": "Estadísticas (calculadas)", "type": TYPE_NIL, "usage": PROPERTY_USAGE_GROUP}]
	for group in _INSPECTOR_STATS:
		list.append({"name": group[0], "type": TYPE_NIL, "usage": PROPERTY_USAGE_SUBGROUP, "hint_string": group[1]})
		for stat in group[2]:
			list.append({"name": group[1] + stat[0], "type": TYPE_FLOAT, "usage": _READ_ONLY})
	return list


func _get(property: StringName) -> Variant:
	for group in _INSPECTOR_STATS:
		if not String(property).begins_with(group[1]):
			continue
		for stat in group[2]:
			if group[1] + stat[0] == String(property):
				return snappedf(call(stat[1]) * stat[2], 0.001)
	return null


func _refresh() -> void:
	if Engine.is_editor_hint():
		notify_property_list_changed()
