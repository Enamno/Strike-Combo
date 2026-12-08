## Máquina de estados genérica. Sus hijos (State) son los estados posibles
## y solo el estado actual recibe input y updates.
class_name StateMachine
extends Node

signal state_changed(previous: StringName, current: StringName)

@export var initial_state: State

var current_state: State


func _ready() -> void:
	for child in get_children():
		if child is State:
			child.state_machine = self
	# Espera a que el personaje (owner) esté listo antes de entrar al primer estado.
	await owner.ready
	current_state = initial_state if initial_state else get_child(0) as State
	current_state.enter()


func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)


func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	var next := get_node_or_null(NodePath(state_name)) as State
	if next == null:
		push_error("StateMachine: no existe el estado '%s'." % state_name)
		return

	var previous := current_state.name
	current_state.exit()
	current_state = next
	current_state.enter(msg)
	state_changed.emit(previous, current_state.name)
