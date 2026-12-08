## Bloqueo del jugador (mantener clic derecho). Ctrl sale del bloqueo esquivando.
## Toda la lógica del bloqueo está en BlockState.
extends BlockState


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed("dodge") and character.can_afford(character.get_dodge_cost()):
		state_machine.transition_to(&"Dodge")
