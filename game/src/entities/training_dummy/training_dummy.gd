## Muñeco de práctica: recibe golpes, muestra el daño y se reinicia solo.
##
## - Cada golpe: destello rojo, retroceso y número de daño.
## - Postura en 0: queda aturdido (se inclina) unos segundos.
## - Vida en 0: queda "derrotado" y se restaura tras un momento.
##
## Ataque opcional ('attack_enabled'), para practicar el bloqueo:
##   reposo -> AVISO (brillo naranja, brazo arriba, "¡!") -> GOLPE -> recuperación -> reposo
## Si se le rompe la postura o se lo derrota durante el aviso, el ataque se cancela.
class_name TrainingDummy
extends StaticBody3D

enum AttackPhase { IDLE, TELEGRAPH, STRIKE, RECOVER }

const FLASH_TIME := 0.08
const STRIKE_TIME := 0.15
const RECOVER_TIME := 0.5
const FIRST_ATTACK_DELAY := 1.0   ## Espera al entrar en rango antes del primer ataque

@export var stagger_duration := 1.5
@export var reset_delay := 2.0

@export_group("Ataque (práctica)")
@export var attack_enabled := false
@export var attack: AttackData
@export var attack_interval := 3.0    ## Segundos entre ataques
@export var telegraph_time := 0.7     ## Duración del aviso: tiempo para reaccionar
@export var attack_range := 2.3       ## Distancia (centro a centro) a la que ataca
@export var turn_speed := 6.0

@onready var stats: StatsComponent = $StatsComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var _hitbox: Hitbox = $Hitbox
@onready var _visual: Node3D = $Visual
@onready var _arm: Node3D = $Visual/Arm
@onready var _body_mesh: MeshInstance3D = $Visual/Body
@onready var _status_label: Label3D = $StatusLabel

var _flash_material := _make_overlay(Color(1.0, 0.2, 0.2, 0.6))
var _telegraph_material := _make_overlay(Color(1.0, 0.55, 0.0, 0.45))
var _status := ""
var _stunned := false
var _phase := AttackPhase.IDLE
var _phase_timer := 0.0
var _in_range := false


func _ready() -> void:
	_hitbox.source = self
	_hitbox.attacker = stats
	hurtbox.hit_received.connect(_on_hit_received)
	stats.health.changed.connect(func(_c: float, _m: float) -> void: _update_label())
	stats.poise.depleted.connect(_on_poise_broken)
	stats.health.depleted.connect(_on_defeated)
	_update_label()


func _physics_process(delta: float) -> void:
	if attack_enabled and attack:
		_update_attack(delta)


# --- Ataque --------------------------------------------------------------------

func _update_attack(delta: float) -> void:
	var target := get_tree().get_first_node_in_group(&"player") as Node3D
	if _stunned or stats.is_dead() or target == null:
		return

	var in_range := global_position.distance_to(target.global_position) <= attack_range
	if _phase == AttackPhase.IDLE:
		if not in_range:
			_in_range = false
			return
		if not _in_range:   # recién entró en rango
			_in_range = true
			_phase_timer = FIRST_ATTACK_DELAY

	if _phase == AttackPhase.IDLE or _phase == AttackPhase.TELEGRAPH:
		_face(target, delta)

	_phase_timer -= delta
	if _phase_timer > 0.0:
		return

	match _phase:
		AttackPhase.IDLE:
			_start_telegraph()
		AttackPhase.TELEGRAPH:
			_start_strike()
		AttackPhase.STRIKE:
			_hitbox.deactivate()
			_set_phase(AttackPhase.RECOVER, RECOVER_TIME)
		AttackPhase.RECOVER:
			_set_phase(AttackPhase.IDLE, attack_interval)


func _start_telegraph() -> void:
	_set_phase(AttackPhase.TELEGRAPH, telegraph_time)
	_body_mesh.material_overlay = _telegraph_material
	_set_status("¡!")
	create_tween().tween_property(_arm, "rotation_degrees:x", 70.0, telegraph_time * 0.6)


func _start_strike() -> void:
	_set_phase(AttackPhase.STRIKE, STRIKE_TIME)
	_body_mesh.material_overlay = null
	_set_status("")
	_hitbox.activate(attack)
	var tween := create_tween()
	tween.tween_property(_arm, "rotation_degrees:x", -30.0, STRIKE_TIME)
	tween.tween_property(_arm, "rotation_degrees:x", 0.0, RECOVER_TIME)


## Cancela un ataque en curso (al ser aturdido o derrotado).
func _cancel_attack() -> void:
	_hitbox.deactivate()
	_body_mesh.material_overlay = null
	_set_phase(AttackPhase.IDLE, attack_interval)
	create_tween().tween_property(_arm, "rotation_degrees:x", 0.0, 0.2)


func _set_phase(phase: AttackPhase, duration: float) -> void:
	_phase = phase
	_phase_timer = duration


## Gira suavemente para mirar al objetivo (el frente del muñeco es -Z).
func _face(target: Node3D, delta: float) -> void:
	var to_target := target.global_position - global_position
	to_target.y = 0.0
	if to_target.is_zero_approx():
		return
	var target_yaw := atan2(-to_target.x, -to_target.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, turn_speed * delta)


# --- Recibir golpes ------------------------------------------------------------

func _on_hit_received(info: DamageInfo, source: Node3D, damage: float, _blocked: bool) -> void:
	_flash()
	_knockback(source)
	DamageNumber.spawn(get_parent(), global_position + Vector3.UP * 2.0, damage)


func _on_poise_broken() -> void:
	if stats.is_dead():
		return
	_stunned = true
	_cancel_attack()
	_set_status("¡ATURDIDO!")
	var tween := create_tween()
	tween.tween_property(_visual, "rotation_degrees:x", -20.0, 0.1)
	tween.tween_interval(stagger_duration)
	tween.tween_property(_visual, "rotation_degrees:x", 0.0, 0.25)
	tween.tween_callback(_end_stagger)


func _end_stagger() -> void:
	_stunned = false
	stats.poise.refill()
	if not stats.is_dead():
		_set_status("")


func _on_defeated() -> void:
	_cancel_attack()
	hurtbox.invulnerable = true
	_set_status("DERROTADO")
	await get_tree().create_timer(reset_delay).timeout
	stats.health.refill()
	stats.poise.refill()
	hurtbox.invulnerable = false
	_set_status("")


func _flash() -> void:
	_body_mesh.material_overlay = _flash_material
	await get_tree().create_timer(FLASH_TIME).timeout
	# Si seguía avisando, vuelve el brillo naranja del aviso.
	_body_mesh.material_overlay = _telegraph_material if _phase == AttackPhase.TELEGRAPH else null


## Pequeño empujón visual alejándose del atacante.
func _knockback(source: Node3D) -> void:
	var away := global_position - source.global_position
	away.y = 0.0
	var offset := global_basis.inverse() * (away.normalized() * 0.15)   # a coordenadas locales
	var tween := create_tween()
	tween.tween_property(_visual, "position", offset, 0.05)
	tween.tween_property(_visual, "position", Vector3.ZERO, 0.15)


# --- Etiqueta ------------------------------------------------------------------

func _set_status(text: String) -> void:
	_status = text
	_update_label()


func _update_label() -> void:
	_status_label.text = "%d / %d" % [ceili(stats.health.current), stats.health.maximum]
	if _status != "":
		_status_label.text = _status + "\n" + _status_label.text


static func _make_overlay(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material
