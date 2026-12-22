## Pieza de armadura: casco, pechera, rodilleras, botas o capa.
## Un archivo .tres por pieza en data/armor/.
##
## Cada pieza va asociada a un atributo y da 1 punto NETO, sorteado al obtenerla (ver roll):
## - Ligera: +1.
## - Media:  +2 y −1.
## - Pesada: +4 y −3.
## Los positivos caen al azar en los stats del atributo (se pueden repetir, pero en 3 stats
## distintos como mucho). Después los negativos caen al azar SOLO en stats sin positivos.
class_name ArmorData
extends EquipmentData

enum Tier { LIGHT, MEDIUM, HEAVY }

const POSITIVE_POINTS := {Tier.LIGHT: 1, Tier.MEDIUM: 2, Tier.HEAVY: 4}
const NEGATIVE_POINTS := {Tier.LIGHT: 0, Tier.MEDIUM: 1, Tier.HEAVY: 3}
const MAX_POSITIVE_STATS := 3   ## Deja al menos un stat libre para los negativos
const TIER_NAMES := {Tier.LIGHT: "Ligera", Tier.MEDIUM: "Media", Tier.HEAVY: "Pesada"}

@export var slot: EquipmentSlot.Slot = EquipmentSlot.Slot.HELMET   ## Espacio fijo de la pieza
@export var tier: Tier = Tier.LIGHT
## Atributos posibles: al sortear se elige uno al azar (el casco: Fuerza o Inteligencia).
@export var attributes: Array[StringName] = []


## Sortea los puntos de una pieza concreta: nombre del método de Attributes -> puntos.
func roll(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var points := {}
	if attributes.is_empty():
		return points
	var stats := Attributes.stats_of(attributes[rng.randi_range(0, attributes.size() - 1)])

	for i in POSITIVE_POINTS[tier]:
		var choices: Array = points.keys() if points.size() >= MAX_POSITIVE_STATS else stats
		var stat: StringName = choices[rng.randi_range(0, choices.size() - 1)]
		points[stat] = points.get(stat, 0) + 1

	var free := stats.filter(func(s: StringName) -> bool: return not points.has(s))
	for i in NEGATIVE_POINTS[tier]:
		var stat: StringName = free[rng.randi_range(0, free.size() - 1)]
		points[stat] = points.get(stat, 0) - 1
	return points
