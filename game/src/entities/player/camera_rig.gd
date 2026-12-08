## Cámara en tercera persona controlada con el mouse.
##
## Estructura esperada:
##   CameraRig (Node3D)        -> gira en horizontal (yaw)
##   └── SpringArm3D           -> gira en vertical (pitch) y evita atravesar paredes
##       └── Camera3D
class_name CameraRig
extends Node3D

@export var mouse_sensitivity := 0.003
@export_range(-89.0, 0.0) var min_pitch_degrees := -60.0
@export_range(0.0, 89.0) var max_pitch_degrees := 30.0

@onready var _spring_arm: SpringArm3D = $SpringArm3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Evita que el brazo de la cámara choque con el propio personaje.
	if owner is CollisionObject3D:
		_spring_arm.add_excluded_object(owner.get_rid())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(event.relative)
	elif event.is_action_pressed("toggle_mouse"):
		_set_mouse_captured(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)
	elif event is InputEventMouseButton and event.pressed:
		_set_mouse_captured(true)


## Convierte el input 2D (WASD) en una dirección 3D relativa a hacia dónde mira la cámara.
func get_move_direction(input: Vector2) -> Vector3:
	var direction := global_basis * Vector3(input.x, 0.0, input.y)
	direction.y = 0.0
	return direction.normalized()


## Hacia dónde mira la cámara, en el plano horizontal.
func get_forward() -> Vector3:
	var forward := -global_basis.z
	forward.y = 0.0
	return forward.normalized()


func _rotate_camera(mouse_delta: Vector2) -> void:
	rotation.y -= mouse_delta.x * mouse_sensitivity
	_spring_arm.rotation.x = clampf(
		_spring_arm.rotation.x - mouse_delta.y * mouse_sensitivity,
		deg_to_rad(min_pitch_degrees),
		deg_to_rad(max_pitch_degrees)
	)


func _set_mouse_captured(captured: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE
