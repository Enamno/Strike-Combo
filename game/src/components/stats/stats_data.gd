## Conjunto de estadísticas de un personaje. Un archivo .tres por tipo de personaje
## (ej. data/stats/player_stats.tres, data/stats/dummy_stats.tres).
class_name StatsData
extends Resource

@export var health: PoolConfig
@export var stamina: PoolConfig
@export var mana: PoolConfig
@export var poise: PoolConfig   ## Postura: si llega a 0, el personaje queda aturdido
