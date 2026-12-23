## Cuerpo humanoide articulado que lleva las armas y sus golpes. No se ve: lo que se dibuja
## es su CharacterModel, que sigue los mismos movimientos con animaciones de verdad.
##
## Anima por código, sin archivos de animación:
## - Piernas: ciclo de paso según la velocidad del CharacterBody3D; pose de salto en el aire.
## - Brazos: balanceo al caminar; golpes (por brazo) y guardia mediante tweens.
##
## Articulaciones: Hips → Chest → ShoulderR/L → ElbowR/L → HandR/L
##                 Hips → HipR/L → KneeR/L → FootR/L
## Sockets de equipo: MainHandSocket, OffHandSocket, HelmetSocket, ChestSocket,
##                    CapeSocket, KneeSocketR/L, FootSocketR/L.
##
## Convención de ángulos (grados):
##   hombro X+ = levantar el brazo hacia adelante · hombro Y+ = llevarlo hacia el centro (brazo derecho)
##   codo X+ = doblar el antebrazo hacia adelante · cadera X+ = pierna adelante · rodilla X- = doblar
class_name Mannequin
extends Node3D

enum ArmSide { RIGHT, LEFT }

const IDLE_SHOULDER := Vector3(15.0, 0.0, 8.0)   ## Z = separación del cuerpo
const IDLE_ELBOW := 50.0                          ## Codo doblado: el arma apunta adelante-abajo
const GUARD_SHOULDER := Vector3(60.0, 30.0, 0.0)
const GUARD_ELBOW := 90.0
const THRUST_YAW := 8.0                           ## Golpe recto: apunta un poco al centro
const OVERHEAD_RAISED := 165.0                    ## Golpe vertical: brazo sobre la cabeza
const OVERHEAD_LOWERED := 35.0                    ## ...y termina adelante-abajo
const UPPERCUT_LOW := -10.0                       ## Gancho ascendente: puño abajo...
const UPPERCUT_HIGH := 150.0                      ## ...y sube por delante de la cara
const SPIN_SHOULDER := Vector3(90.0, -30.0, 0.0)  ## Giro: brazo adelante en diagonal (de costado, la hoja no alcanza a quien está pegado)
const HIT_CHEST_TILT := 25.0                     ## Torso hacia atrás al recibir un golpe
const HIT_SHOULDER := Vector3(-25.0, 0.0, 45.0)  ## Brazos abiertos hacia atrás

## Cuerpo físico del que se lee la velocidad para animar las piernas.
@export var body: CharacterBody3D
## Color de la ropa (torso y brazos). Distingue al jugador de los enemigos.
@export var body_color := Color(0.2, 0.45, 0.85)
@export var stride_frequency := 2.4    ## Radianes del ciclo de paso por metro recorrido
@export var leg_swing_degrees := 28.0
@export var arm_swing_degrees := 18.0
@export var flash_energy := 1.5   ## Brillo del destello al recibir un golpe
@export_group("Aspecto")
@export var sex := CharacterModel.Sex.MALE
@export var hair := "Hair_SimpleParted"
@export var cloth_tint := Color.WHITE   ## Tiñe la ropa del modelo

@onready var _chest: Node3D = $Hips/Chest
@onready var _shoulders := {ArmSide.RIGHT: $Hips/Chest/ShoulderR, ArmSide.LEFT: $Hips/Chest/ShoulderL}
@onready var _elbows := {ArmSide.RIGHT: $Hips/Chest/ShoulderR/ElbowR, ArmSide.LEFT: $Hips/Chest/ShoulderL/ElbowL}
@onready var _hips := {ArmSide.RIGHT: $Hips/HipR, ArmSide.LEFT: $Hips/HipL}
@onready var _knees := {ArmSide.RIGHT: $Hips/HipR/KneeR, ArmSide.LEFT: $Hips/HipL/KneeL}

var _busy := {ArmSide.RIGHT: false, ArmSide.LEFT: false}   ## Brazo ocupado (golpe o guardia)
var _tweens := {}
var _material: StandardMaterial3D   ## Material del cuerpo (propio de esta instancia)
var _flash_tween: Tween
var _phase := 0.0
var model: CharacterModel   ## Cuerpo visible; el maniquí queda oculto y lleva los golpes


func _ready() -> void:
	_build_model()
	_apply_body_color()
	for side in ArmSide.values():
		_set_arm(side, _idle_shoulder(side), IDLE_ELBOW)


## Oculta las formas simples y pone el modelo, que copia el equipo colgado de los sockets.
func _build_model() -> void:
	for mesh in find_children("*", "MeshInstance3D", true, false):
		mesh.visible = false
	model = CharacterModel.new()
	model.name = "Model"
	model.sex = sex
	model.hair = hair
	model.cloth_tint = cloth_tint
	add_child(model)
	for slot: EquipmentSlot.Slot in EquipmentSlot.SOCKET_NAMES:
		var socket := find_child(EquipmentSlot.SOCKET_NAMES[slot][0], true, false)
		socket.child_entered_tree.connect(func(_n: Node) -> void: _sync_socket.call_deferred(slot, socket))
		socket.child_exiting_tree.connect(func(_n: Node) -> void: _sync_socket.call_deferred(slot, socket))
		_sync_socket.call_deferred(slot, socket)   # lo equipado antes de existir el modelo


func _sync_socket(slot: EquipmentSlot.Slot, socket: Node3D) -> void:
	if not is_inside_tree():
		return
	var items := socket.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	var item: Node3D = items.back() if not items.is_empty() else null
	if slot == EquipmentSlot.Slot.MAIN_HAND or slot == EquipmentSlot.Slot.OFF_HAND:
		model.set_held("r" if slot == EquipmentSlot.Slot.MAIN_HAND else "l", item)
		return
	model.set_worn(slot, item.get_meta("tier", ArmorData.Tier.LIGHT) if item else CharacterModel.NOTHING)
	for socket_name in EquipmentSlot.SOCKET_NAMES[slot]:   # el modelo ya muestra la prenda
		for visual in find_child(socket_name, true, false).get_children():
			visual.visible = false


## Material propio por instancia (el de la escena se comparte entre todos los maniquíes).
func _apply_body_color() -> void:
	_material = StandardMaterial3D.new()
	_material.albedo_color = body_color
	_material.emission_enabled = true
	_material.emission_energy_multiplier = 0.0
	for path in ["Hips/Chest/Torso", "Hips/Chest/ShoulderR/UpperArm", "Hips/Chest/ShoulderL/UpperArm"]:
		(get_node(path) as MeshInstance3D).material_override = _material


## Destello al recibir un golpe: el cuerpo brilla con 'color' y se apaga en 'duration' s.
func flash(color := Color.WHITE, duration := 0.15) -> void:
	if _material == null:
		return
	if _flash_tween:
		_flash_tween.kill()
	model.flash(color, duration)
	_material.emission = color
	_material.emission_energy_multiplier = flash_energy
	_flash_tween = create_tween()
	_flash_tween.tween_property(_material, "emission_energy_multiplier", 0.0, duration)


func _process(delta: float) -> void:
	var speed := 0.0
	var airborne := false
	if body:
		speed = Vector2(body.velocity.x, body.velocity.z).length()
		airborne = not body.is_on_floor()
	_phase += delta * speed * stride_frequency
	_animate_legs(delta, speed, airborne)
	_animate_free_arms(speed)
	var local_velocity := global_basis.inverse() * body.velocity if body else Vector3.ZERO
	model.update(delta, local_velocity, airborne)


# --- API para los estados -----------------------------------------------------

## Golpe con un brazo, sincronizado con los tiempos del AttackData.
## speed = velocidad de ataque (2.0 = el golpe dura la mitad).
func play_attack(side: ArmSide, attack: AttackData, speed := 1.0) -> void:
	model.play_attack(side == ArmSide.RIGHT, attack, speed)
	var startup := attack.startup_time / speed
	var active := attack.active_time / speed
	var recovery := attack.recovery_time / speed
	_busy[side] = true
	var s := _side_sign(side)
	var tween := _new_tween(side)

	if attack.motion == AttackData.Motion.THRUST:
		_tween_arm(tween, side, Vector3(45.0, THRUST_YAW * s, 0.0), 110.0, startup)
		_tween_arm(tween, side, Vector3(88.0, THRUST_YAW * s, 0.0), 0.0, active)
	elif attack.motion == AttackData.Motion.OVERHEAD:   # arma sobre la cabeza y baja de golpe
		_tween_arm(tween, side, Vector3(OVERHEAD_RAISED, THRUST_YAW * s, 0.0), 40.0, startup)
		_tween_arm(tween, side, Vector3(OVERHEAD_LOWERED, THRUST_YAW * s, 0.0), 0.0, active)
	elif attack.motion == AttackData.Motion.UPPERCUT:   # de abajo hacia arriba, codo doblado
		_tween_arm(tween, side, Vector3(UPPERCUT_LOW, THRUST_YAW * s, 0.0), 100.0, startup)
		_tween_arm(tween, side, Vector3(UPPERCUT_HIGH, THRUST_YAW * s, 0.0), 70.0, active)
	elif attack.motion == AttackData.Motion.SPIN:   # brazo al costado; el torso da una vuelta
		var shoulder := SPIN_SHOULDER
		shoulder.y *= s
		_tween_arm(tween, side, shoulder, 0.0, startup)
		tween.tween_property(_chest, "rotation_degrees:y", 360.0 * s, active).from(0.0)
		tween.tween_callback(func() -> void: _chest.rotation_degrees.y = 0.0)
	else:   # SWING: barrido horizontal con el brazo al frente
		_tween_arm(tween, side, Vector3(90.0, attack.swing_from_degrees * s, 0.0), attack.elbow_bend_degrees, startup)
		_tween_arm(tween, side, Vector3(90.0, attack.swing_to_degrees * s, 0.0), attack.elbow_bend_degrees, active)

	_tween_arm(tween, side, _idle_shoulder(side), IDLE_ELBOW, recovery)
	tween.tween_callback(_release_arm.bind(side))


## Recibir un golpe (retroceso): el torso se echa atrás y los brazos se abren.
func play_hit(duration: float, from_behind := false) -> void:
	model.play_hit(duration, from_behind)
	var hit_time := minf(0.08, duration * 0.3)
	var chest := create_tween()
	chest.tween_property(_chest, "rotation_degrees:x", HIT_CHEST_TILT, hit_time)
	chest.tween_property(_chest, "rotation_degrees:x", 0.0, duration - hit_time)
	for side in ArmSide.values():
		_busy[side] = true
		var shoulder := HIT_SHOULDER
		shoulder.z *= _side_sign(side)
		var tween := _new_tween(side)
		_tween_arm(tween, side, shoulder, 20.0, hit_time)
		_tween_arm(tween, side, _idle_shoulder(side), IDLE_ELBOW, duration - hit_time)
		tween.tween_callback(_release_arm.bind(side))


## Vuelve rápido a la pose de reposo (al salir del ataque antes de tiempo).
func end_attacks() -> void:
	model.stop_action()
	for side in ArmSide.values():
		if _busy[side]:
			var tween := _new_tween(side)
			_tween_arm(tween, side, _idle_shoulder(side), IDLE_ELBOW, 0.12)
			tween.tween_callback(_release_arm.bind(side))


func set_guard(active: bool) -> void:
	model.set_guard(active)
	for side in ArmSide.values():
		var tween := _new_tween(side)
		if active:
			_busy[side] = true
			var shoulder := GUARD_SHOULDER
			shoulder.y *= _side_sign(side)
			_tween_arm(tween, side, shoulder, GUARD_ELBOW, 0.1)
		else:
			_tween_arm(tween, side, _idle_shoulder(side), IDLE_ELBOW, 0.12)
			tween.tween_callback(_release_arm.bind(side))


# --- Locomoción ---------------------------------------------------------------

func _animate_legs(delta: float, speed: float, airborne: bool) -> void:
	var blend := clampf(delta * 15.0, 0.0, 1.0)
	if airborne:
		_blend_leg(ArmSide.RIGHT, 25.0, -50.0, blend)
		_blend_leg(ArmSide.LEFT, -10.0, -20.0, blend)
		return

	var intensity := clampf(speed / 4.0, 0.0, 1.5)
	for side in ArmSide.values():
		var cycle := _phase + (0.0 if side == ArmSide.RIGHT else PI)
		var hip := sin(cycle) * leg_swing_degrees * intensity
		var knee := -maxf(0.0, -cos(cycle)) * 40.0 * intensity   # dobla al llevar la pierna atrás
		_blend_leg(side, hip, knee, blend)


func _animate_free_arms(speed: float) -> void:
	var intensity := clampf(speed / 4.0, 0.0, 1.5)
	for side in ArmSide.values():
		if _busy[side]:
			continue
		# Cada brazo se balancea opuesto a su pierna.
		var cycle := _phase + (PI if side == ArmSide.RIGHT else 0.0)
		var shoulder := _idle_shoulder(side)
		shoulder.x += sin(cycle) * arm_swing_degrees * intensity
		_set_arm(side, shoulder, IDLE_ELBOW)


# --- Utilidades ---------------------------------------------------------------

func _blend_leg(side: ArmSide, hip_x: float, knee_x: float, weight: float) -> void:
	_hips[side].rotation_degrees.x = lerpf(_hips[side].rotation_degrees.x, hip_x, weight)
	_knees[side].rotation_degrees.x = lerpf(_knees[side].rotation_degrees.x, knee_x, weight)


func _set_arm(side: ArmSide, shoulder: Vector3, elbow: float) -> void:
	_shoulders[side].rotation_degrees = shoulder
	_elbows[side].rotation_degrees.x = elbow


func _tween_arm(tween: Tween, side: ArmSide, shoulder: Vector3, elbow: float, duration: float) -> void:
	tween.tween_property(_shoulders[side], "rotation_degrees", shoulder, duration)
	tween.parallel().tween_property(_elbows[side], "rotation_degrees:x", elbow, duration)


func _new_tween(side: ArmSide) -> Tween:
	var previous: Tween = _tweens.get(side)
	if previous and previous.is_valid():
		previous.kill()
		_chest.rotation_degrees.y = 0.0   # un giro interrumpido no deja el torso torcido
	var tween := create_tween()
	_tweens[side] = tween
	return tween


func _release_arm(side: ArmSide) -> void:
	_busy[side] = false


func _idle_shoulder(side: ArmSide) -> Vector3:
	return Vector3(IDLE_SHOULDER.x, 0.0, IDLE_SHOULDER.z * _side_sign(side))


## +1 brazo derecho, -1 izquierdo: refleja ángulos laterales.
func _side_sign(side: ArmSide) -> float:
	return 1.0 if side == ArmSide.RIGHT else -1.0
