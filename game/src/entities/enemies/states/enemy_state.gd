## Base de los estados de IA del enemigo: da acceso tipado al Enemy.
class_name EnemyState
extends CharacterState

@onready var enemy := owner as Enemy


## Movimiento común: camina según move_intent mirando al jugador.
func move_facing_target(delta: float) -> void:
	enemy.accelerate_towards(enemy.move_intent, enemy.get_walk_speed(), delta)
	enemy.face_direction(enemy.direction_to_target(), delta)
	enemy.apply_gravity(delta)
	enemy.move_and_slide()
