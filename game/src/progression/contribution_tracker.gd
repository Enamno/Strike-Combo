## Participación en la pelea contra UN personaje (lo tiene cada víctima).
## Al morir, su experiencia se reparte en dos niveles:
##   1. Entre los participantes, según su participación total (grupo).
##   2. Dentro de cada participante, entre sus piezas según cómo se usó cada una.
## Participación = daño hecho con un arma, daño bloqueado con una pieza o daño recibido (armaduras).
## Se mide en proporción, así que un jefe con mucha vida no da más experiencia por eso.
class_name ContributionTracker
extends RefCounted

## Espacio especial: todas las armaduras puestas (se reparte en partes iguales entre ellas).
const ARMOR := -2

var _by_participant := {}   # Node -> {espacio -> cantidad}


func record(participant: Node, slot: int, amount: float) -> void:
	if participant == null or amount <= 0.0:
		return
	var slots: Dictionary = _by_participant.get_or_add(participant, {})
	slots[slot] = slots.get(slot, 0.0) + amount


func clear() -> void:
	_by_participant.clear()


## Reparte 'experience': devuelve {participante -> {espacio -> experiencia}}.
func distribute(experience: float) -> Dictionary:
	var result := {}
	var total := 0.0
	for participant in _by_participant:
		total += _sum(_by_participant[participant])
	if total <= 0.0:
		return result
	for participant in _by_participant:
		if not is_instance_valid(participant):
			continue
		var slots: Dictionary = _by_participant[participant]
		var share := {}
		for slot in slots:
			share[slot] = experience * slots[slot] / total
		result[participant] = share
	return result


static func _sum(slots: Dictionary) -> float:
	var total := 0.0
	for slot in slots:
		total += slots[slot]
	return total
