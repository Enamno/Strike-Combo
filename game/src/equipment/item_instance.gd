## Una pieza concreta que tiene el jugador: la pieza base (EquipmentData, compartida) más
## su progreso propio (nivel y puntos repartidos). Dos espadones pueden tener builds distintas.
##
## Puntos por nivel: arma de 2 manos +2, arma/escudo de 1 mano +1, armadura +1.
## Los stats de la pieza base son el nivel 1; al subir, el jugador pone los puntos donde quiera.
## Cada stat de la pieza (base + repartidos) tiene un tope de MAX_STAT_POINTS.
## Los puntos repartidos son permanentes (reasignar requerirá un objeto, más adelante).
class_name ItemInstance
extends Resource

const MAX_LEVEL := 20
const MAX_STAT_POINTS := 20
## Experiencia para pasar del nivel L al siguiente: XP_BASE × XP_GROWTH^(L−1).
## Exponencial: los primeros niveles llegan rápido (≈10 comunes) y los últimos piden dedicación.
const XP_BASE := 100.0
const XP_GROWTH := 1.2

@export var data: EquipmentData
@export_range(1, MAX_LEVEL) var level := 1
## Experiencia hacia el siguiente nivel. Al completarlo la pieza queda lista para forjar
## y deja de acumular hasta que se forje.
@export var experience := 0.0
## Puntos que puso el jugador: nombre del método de Attributes -> puntos.
@export var added_points: Dictionary[StringName, int] = {}
## Puntos sorteados al obtener la pieza (armaduras, ver ArmorData.roll). Quedan fijos.
@export var rolled_points: Dictionary[StringName, int] = {}


func _init(base: EquipmentData = null) -> void:
	data = base
	if base is ArmorData:
		rolled_points.assign(base.roll())


## Puntos de la pieza sin lo repartido por el jugador: base + sorteo.
func _base_points() -> Dictionary:
	var result := data.stat_points.duplicate()
	for stat in rolled_points:
		result[stat] = result.get(stat, 0) + rolled_points[stat]
	return result


static func experience_to_next(from_level: int) -> float:
	return XP_BASE * pow(XP_GROWTH, from_level - 1)


func is_max_level() -> bool:
	return level >= MAX_LEVEL


func is_ready_to_forge() -> bool:
	return not is_max_level() and experience >= experience_to_next(level)


## Suma experiencia (sin pasar del tope del nivel actual).
func add_experience(amount: float) -> void:
	if is_max_level():
		return
	experience = minf(experience + amount, experience_to_next(level))


## Sube de nivel si está lista. (El objeto necesario para forjar se definirá más adelante.)
func forge() -> bool:
	if not is_ready_to_forge():
		return false
	experience = 0.0
	level += 1
	return true


func points_per_level() -> int:
	var hand := data as HandItemData
	return 2 if hand and hand.is_two_handed() else 1


func earned_points() -> int:
	return (level - 1) * points_per_level()


func spent_points() -> int:
	var total := 0
	for stat in added_points:
		total += added_points[stat]
	return total


func unspent_points() -> int:
	return earned_points() - spent_points()


## Puntos de la pieza en un stat: base + repartidos.
func points_in(stat: StringName) -> int:
	return _base_points().get(stat, 0) + added_points.get(stat, 0)


func can_add_point(stat: StringName) -> bool:
	return unspent_points() > 0 and points_in(stat) < MAX_STAT_POINTS


func add_point(stat: StringName) -> bool:
	if not can_add_point(stat):
		return false
	added_points[stat] = added_points.get(stat, 0) + 1
	return true


## Todos los puntos de la pieza (base + repartidos), como EquipmentData.stat_points.
func get_stat_points() -> Dictionary:
	var result := _base_points()
	for stat in added_points:
		result[stat] = result.get(stat, 0) + added_points[stat]
	return result
