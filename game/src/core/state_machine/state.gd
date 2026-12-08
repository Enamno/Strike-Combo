## Estado base. Cada estado es un Node hijo de un StateMachine.
## Se sobrescriben solo los métodos que el estado necesita.
class_name State
extends Node

## Lo asigna el StateMachine al iniciar. Úsalo para cambiar de estado:
##   state_machine.transition_to(&"Move")
var state_machine: StateMachine


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
