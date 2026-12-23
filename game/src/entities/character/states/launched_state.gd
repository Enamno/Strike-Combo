## Levantamiento (control duro): sale disparado hacia arriba y no puede actuar hasta tocar el suelo.
## Cada golpe recibido en el aire lo deja suspendido (el swing del atacante + margen), así que un
## combo aéreo lo mantiene arriba. msg: { "air_time": float } = segundos en el aire sin golpes
## (100% de control = 1 s; ya incluye Rencor y tenacidad).
class_name LaunchedState
extends CharacterState

const MIN_TIME_BEFORE_LANDING := 0.1   ## Evita "aterrizar" en el mismo frame del despegue

var _elapsed := 0.0


func enter(msg: Dictionary = {}) -> void:
	var air_time: float = msg.get("air_time", 1.0)
	_elapsed = 0.0
	# Tiro vertical: sube y baja en air_time → v = g · t / 2
	character.velocity = Vector3(0.0, character.gravity_strength() * air_time * 0.5, 0.0)
	character.body.play_hit(air_time)
	character.body.model.play_fling(air_time)


func physics_update(delta: float) -> void:
	_elapsed += delta
	character.velocity.x = 0.0
	character.velocity.z = 0.0
	character.apply_gravity(delta)
	character.move_and_slide()
	if _elapsed >= MIN_TIME_BEFORE_LANDING and character.is_on_floor():
		state_machine.transition_to(character.idle_state)


func exit() -> void:
	character.body.model.stop_action()
