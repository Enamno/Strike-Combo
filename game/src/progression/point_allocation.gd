## Borrador del reparto de puntos de nivel (pantalla de personaje).
##
## - Se reparte sobre una copia (preview) de los atributos; nada cambia hasta confirm().
## - +4 a un atributo (sube sus 4 estadísticas en 1) o +1 a una estadística suelta.
## - Solo se puede deshacer lo puesto en este borrador: lo confirmado es permanente
##   (reasignar requerirá un objeto especial, más adelante).
## - Respeta las reglas de Attributes: tope de 20 por estadística; un atributo no sube si
##   alguna de sus estadísticas pasaría de 20.
class_name PointAllocation
extends RefCounted

var preview: Attributes

var _original: Attributes
var _budget: int


## budget = puntos sin repartir (CharacterLevel.unspent_points).
func _init(attributes: Attributes, budget: int) -> void:
	_original = attributes
	_budget = budget
	preview = attributes.duplicate()
	preview.stat_points = attributes.stat_points.duplicate()   # copia propia: no tocar el original
	preview.equipment_points = attributes.equipment_points   # las estadísticas mostradas incluyen el equipo


func remaining() -> int:
	return _budget - spent()


func spent() -> int:
	return preview.total_points() - _original.total_points()


func has_changes() -> bool:
	return spent() > 0


# --- Atributos (de a 4) ---------------------------------------------------------

func can_add_attribute(attribute: StringName) -> bool:
	var next: int = preview.get(attribute) + Attributes.STATS_PER_ATTRIBUTE
	return remaining() >= Attributes.STATS_PER_ATTRIBUTE \
			and next <= mini(Attributes.MAX_ATTRIBUTE_POINTS, preview.max_attribute_points(attribute))


func add_attribute(attribute: StringName) -> bool:
	if not can_add_attribute(attribute):
		return false
	preview.set(attribute, preview.get(attribute) + Attributes.STATS_PER_ATTRIBUTE)
	return true


func can_remove_attribute(attribute: StringName) -> bool:
	return preview.get(attribute) > _original.get(attribute)


func remove_attribute(attribute: StringName) -> bool:
	if not can_remove_attribute(attribute):
		return false
	preview.set(attribute, preview.get(attribute) - Attributes.STATS_PER_ATTRIBUTE)
	return true


# --- Estadísticas sueltas (de a 1) ------------------------------------------------

func can_add_stat(stat: StringName) -> bool:
	return remaining() >= 1 and preview.effective_points(stat) < Attributes.MAX_STAT_POINTS


func add_stat(stat: StringName) -> bool:
	if not can_add_stat(stat):
		return false
	preview.set_stat_points(stat, preview.get_stat_points(stat) + 1)
	return true


func can_remove_stat(stat: StringName) -> bool:
	return preview.get_stat_points(stat) > _original.get_stat_points(stat)


func remove_stat(stat: StringName) -> bool:
	if not can_remove_stat(stat):
		return false
	preview.set_stat_points(stat, preview.get_stat_points(stat) - 1)
	return true


# --- Confirmar / descartar --------------------------------------------------------

## Pasa el borrador a los atributos reales (permanente) y actualiza vida, stamina, etc.
func confirm(stats: StatsComponent = null) -> void:
	_budget -= spent()
	_original.stat_points = preview.stat_points.duplicate()   # primero los sueltos: limitan al atributo
	for attribute in [&"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma"]:
		_original.set(attribute, preview.get(attribute))
	if stats:
		stats.refresh_pools()
	discard()


## Vuelve a empezar desde lo confirmado.
func discard() -> void:
	preview = _original.duplicate()
	preview.stat_points = _original.stat_points.duplicate()
	preview.equipment_points = _original.equipment_points
