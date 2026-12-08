## Qué tan bien bloquea un objeto de mano (escudo, arma) o las manos vacías.
## Se guarda como sub-recurso dentro de cada arma/escudo; el bloqueo sin armas está en data/blocks/.
class_name BlockStats
extends Resource

@export_range(0.0, 1.0) var damage_reduction := 0.5   ## Fracción del daño (y de la postura) que se absorbe
@export_range(0.0, 360.0) var angle_degrees := 90.0    ## Arco frontal cubierto
@export_range(0.0, 1.0) var move_speed_multiplier := 0.5   ## Velocidad al caminar bloqueando
