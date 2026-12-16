## Totales del equipo puesto: peso, armadura (se suma a la armadura física), postura extra
## y los puntos por estadística de todas las piezas sumados.
## Es lógica pura (sin nodos) para poder testearla.
class_name EquipmentStats
extends RefCounted

var total_weight := 0.0
var total_defense := 0.0
var total_poise_bonus := 0.0
var load_ratio := 0.0   ## total_weight / capacidad de carga (0 = sin peso, 1 = carga completa)
var stat_points := {}   ## nombre del método de Attributes -> puntos netos (ver EquipmentData)


static func calculate(items: Array, carry_capacity: float) -> EquipmentStats:
	var result := EquipmentStats.new()
	for item in items:
		if item == null:
			continue
		result.total_weight += item.weight
		for stat in item.stat_points:
			result.stat_points[stat] = result.stat_points.get(stat, 0) + item.stat_points[stat]
		if item is ArmorData:
			result.total_defense += item.defense
			result.total_poise_bonus += item.poise_bonus
	if carry_capacity > 0.0:
		result.load_ratio = result.total_weight / carry_capacity
	return result
