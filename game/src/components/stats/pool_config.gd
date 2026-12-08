## Configuración de balanceo de un ResourcePool (stamina, mana, postura, vida).
## Se guarda como sub-recurso dentro de un StatsData (.tres en data/stats/).
class_name PoolConfig
extends Resource

@export var maximum := 100.0
@export_range(0.0, 1.0) var start_ratio := 1.0   ## Con cuánto empieza (1 = lleno, 0 = vacío)
@export var regen_rate := 0.0         ## Puntos por segundo (0 = no se regenera)
@export var regen_delay := 0.0         ## Segundos sin gastar antes de empezar a regenerar

@export_group("Sobregiro")
## Permite gastar aunque no alcance (queda en negativo). Evita "comerse" el input del jugador.
@export var allow_overdraw := false
@export var overdraw_limit := 0.0      ## Hasta cuánto puede bajar de 0

@export_group("Agotamiento")
## Si llega a 0 entra en estado "agotado": no puede gastar y regenera más lento.
@export var exhausts := false
@export_range(0.0, 1.0) var exhaustion_recover_ratio := 0.3   ## % del máximo para salir del agotamiento
@export var exhausted_regen_multiplier := 0.5
