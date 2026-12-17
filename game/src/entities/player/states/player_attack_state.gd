## Ataque del jugador: clic izquierdo encadena el siguiente golpe; Ctrl cancela la
## recuperación esquivando. Toda la lógica del combo está en AttackState.
extends AttackState


func handle_input(event: InputEvent) -> void:
	if character.is_taunted():
		return   # provocado: ataca solo (ver AttackState), sin input
	if event.is_action_pressed("attack_light"):
		queue_next_attack()
	elif event.is_action_pressed("dodge"):
		try_dodge_cancel()

