## Ataque del enemigo: encadena golpes hasta 'planned_hits' (elegido al azar en Chase).
## Toda la lógica del combo está en AttackState.
extends AttackState

@onready var enemy := owner as Enemy


func physics_update(delta: float) -> void:
	if get_step_index() < enemy.planned_hits - 1:
		queue_next_attack()   # se acepta solo desde la fase activa
	super(delta)


func exit() -> void:
	super()
	enemy.start_attack_cooldown()
