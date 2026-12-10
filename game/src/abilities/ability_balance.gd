## Fórmula de eficiencia para balancear habilidades (ver docs/Spell Balance.xlsx).
##
## Unidad común: 100% = 1 golpe básico de un personaje con 0 puntos (10 de daño, 1,67 s).
##   Ofensiva  100% = 10 de daño
##   Control   100% = 1,67 s de aturdimiento o retroceso (cancela 1 golpe)
##   Defensiva 100% = 10 de daño bloqueado o escudo
##   Utilidad  100% = 10 HP curados
##   Movilidad 100% = 6,7 m (caminar 4 m/s × 1,67 s)
##
##        (Σ componentes %) × M_objetivo
## E = ─────────────────────────────────────────────
##      Coste × 10 × (Enfriamiento / 6) × ((1 + Emisión) / 1,6)
##
## Coste: 1 punto = 10% (lo que vale 1 de daño con 0 puntos). 120% de daño = 12 de coste.
## Con stamina y maná a la vez se suman (reparto 50% / 50%: 120% = 6 + 6).
##
## Toda habilidad básica debe quedar con E ≈ 1.
class_name AbilityBalance
extends RefCounted

enum Target { UNDIRECTED, DIRECTED, AREA, GLOBAL }

const TARGET_MULTIPLIERS := {
	Target.UNDIRECTED: 1.0,   ## No dirigido
	Target.DIRECTED: 1.2,     ## Dirigido
	Target.AREA: 1.5,         ## Área de efecto
	Target.GLOBAL: 2.0,       ## Distancia global
}

const REFERENCE_COOLDOWN := 6.0
const REFERENCE_CAST := 0.6
const COST_UNIT_PERCENT := 10.0   ## % de presupuesto que vale 1 punto de coste
const TOLERANCE := 0.05   ## Margen aceptado alrededor de 1


## Eficiencia de una habilidad. Sin coste o sin enfriamiento = INF (gratis, desbalanceada).
static func efficiency(total_percent: float, target: Target, cost: float, cooldown: float, cast_time: float) -> float:
	var price := cost * COST_UNIT_PERCENT * (cooldown / REFERENCE_COOLDOWN) * ((1.0 + cast_time) / (1.0 + REFERENCE_CAST))
	if price <= 0.0:
		return INF if total_percent > 0.0 else 0.0
	return total_percent * TARGET_MULTIPLIERS[target] / price


static func is_balanced(value: float) -> bool:
	return absf(value - 1.0) <= TOLERANCE
