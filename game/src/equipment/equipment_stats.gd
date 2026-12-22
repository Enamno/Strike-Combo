## Totales del equipo puesto: los puntos por estadística de todas las piezas sumados.
## Acepta piezas base (EquipmentData) o concretas (ItemInstance, con su sorteo y sus puntos
## repartidos). Es lógica pura (sin nodos) para poder testearla.
class_name EquipmentStats
extends RefCounted

var stat_points := {}   ## nombre del método de Attributes -> puntos netos (ver EquipmentData)


static func calculate(items: Array) -> EquipmentStats:
	var result := EquipmentStats.new()
	for item in items:
		if item == null:
			continue
		var points: Dictionary = item.get_stat_points() if item is ItemInstance else item.stat_points
		for stat in points:
			result.stat_points[stat] = result.stat_points.get(stat, 0) + points[stat]
	return result
