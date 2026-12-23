## Personaje jugable: la intención sale del teclado y el mouse.
##
## Todo lo común con los enemigos (stats, equipo, combate, estados compartidos)
## está en Character. Aquí solo queda lo propio del control del jugador:
## cámara, correr, saltar y la regla de hacia dónde mira el cuerpo.
class_name Player
extends Character

@export_group("Movimiento")
@export var sprint_multiplier := 1.75   ## Correr = caminar × esto (también mejora con Destreza)
## Shift: soltarlo antes de este tiempo = evadir; mantenerlo más = correr.
@export var evade_tap_time := 0.2

@export_group("Costos de stamina")
@export var sprint_stamina_per_second := 15.0
@export var jump_stamina_cost := 10.0

@export_group("Progresión")
## Nivel con que empieza (para probar; el juego guardado lo reemplazará).
@export_range(1, CharacterLevel.MAX_LEVEL) var starting_level := 1

@onready var _camera_rig: CameraRig = $CameraRig

var _sprint_held_time := 0.0   ## Segundos que lleva presionado Shift


func _ready() -> void:
	super()
	add_to_group(&"player")   # los enemigos buscan su objetivo por este grupo
	progression = CharacterLevel.new()
	progression.level = starting_level
	combo_loadout = ComboLoadout.new()
	PlayerAppearance.apply(body.model, PlayerAppearance.load_sex())


func _physics_process(delta: float) -> void:
	_sprint_held_time = _sprint_held_time + delta if Input.is_action_pressed("sprint") else 0.0


# --- Intención (desde el input) ----------------------------------------------

## Dirección de movimiento según WASD y la cámara (Vector3.ZERO si no hay input).
func get_move_direction() -> Vector3:
	return _camera_rig.get_move_direction(get_input_vector())


## Los golpes salen siempre hacia donde mira la cámara.
func get_attack_direction() -> Vector3:
	return taunt_direction() if is_taunted() else get_camera_forward()


## Golpea quieto si no se mueve; avanza si se mueve (o si está provocado).
func wants_attack_lunge() -> bool:
	return is_taunted() or get_input_vector() != Vector2.ZERO


## El jugador ciego no falla: la ceguera le oscurece la pantalla (ver Hud).
func misses_while_blinded() -> bool:
	return false


func wants_block() -> bool:
	return Input.is_action_pressed("block")


## Evade de lado si se mueve con A/D; si no, hacia atrás (respecto a la cámara).
func get_evade_direction() -> Vector3:
	var side := signf(get_input_vector().x)
	if side != 0.0:
		return _camera_rig.get_move_direction(Vector2(side, 0.0))
	return _camera_rig.get_move_direction(Vector2(0.0, 1.0))


# --- Consultas propias del jugador -------------------------------------------

## WASD como vector 2D (x: izquierda/derecha, y: adelante = negativo, atrás = positivo).
func get_input_vector() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


func get_camera_forward() -> Vector3:
	return _camera_rig.get_forward()


## Hacia dónde debe mirar el personaje:
## siempre hacia la cámara, salvo al retroceder (S) fuera de combate, que mira hacia atrás.
## En combate (5 s tras dar o recibir daño) nunca se da vuelta: retrocede mirando al frente.
## A y D desplazan de lado sin girar el cuerpo.
func get_desired_facing() -> Vector3:
	var forward := get_camera_forward()
	var walking_back := get_input_vector().y > 0.0
	return -forward if walking_back and not stats.is_in_combat() else forward


## ¿Shift mantenido el tiempo suficiente para correr (no es un toque)?
func is_sprint_held() -> bool:
	return Input.is_action_pressed("sprint") and _sprint_held_time >= evade_tap_time


## ¿Este evento es un toque de Shift (soltado rápido)? Entonces se evade.
func is_evade_tap(event: InputEvent) -> bool:
	return event.is_action_released("sprint") and _sprint_held_time < evade_tap_time


## Velocidad según el estado: correr gasta stamina; agotado o con mucho peso se mueve más lento.
func get_move_speed(direction: Vector3, delta: float) -> float:
	var speed := walk_speed
	var wants_sprint := is_sprint_held() and direction != Vector3.ZERO and is_on_floor()
	if wants_sprint and stats.stamina.spend(sprint_stamina_per_second * delta):
		speed = walk_speed * sprint_multiplier
	elif stats.stamina.is_exhausted:
		speed = walk_speed * exhausted_speed_multiplier
	return speed * get_speed_multiplier()


# --- Acciones propias del jugador --------------------------------------------

func try_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor() and not is_rooted() \
			and stats.stamina.spend(jump_stamina_cost):
		velocity.y = jump_velocity
