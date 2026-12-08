## Fórmulas de combate compartidas por todos los personajes.
class_name StatFormulas
extends RefCounted


## Daño final: A² / (A + D), donde D = max(0, defensa − penetración).
## Ataque igual a defensa reduce el daño a la mitad.
static func mitigate(attack: float, defense: float, penetration := 0.0) -> float:
	var effective_defense := maxf(0.0, defense - penetration)
	if attack <= 0.0:
		return 0.0
	return attack * attack / (attack + effective_defense)


## Reducción con rendimiento decreciente: valor × 100 / (100 + R).
## Para enfriamiento, tiempo de emisión y tenacidad. R = 100 → mitad; nunca llega a 0.
static func diminish(value: float, reduction: float) -> float:
	return value * 100.0 / (100.0 + maxf(0.0, reduction))
