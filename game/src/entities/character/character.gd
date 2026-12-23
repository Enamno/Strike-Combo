## Base de todo personaje que combate (jugador y enemigos).
##
## Reúne los componentes (stats, equipo, hurtbox, estados, cuerpo) y las acciones
## básicas que combinan los estados compartidos de src/entities/character/states/.
## Ambos bandos siguen las mismas reglas: stamina, combos, bloqueo, postura y peso.
##
## Las subclases definen de dónde sale la intención:
##   Player -> teclado/mouse      Enemy -> IA
## sobrescribiendo get_move_direction(), get_attack_direction() y wants_block().
class_name Character
extends CharacterBody3D

signal vulnerable_changed(is_vulnerable: bool)

@export_group("Movimiento")
@export var walk_speed := 4.0
@export var acceleration := 30.0     ## m/s² al empezar a moverse
@export var deceleration := 40.0     ## m/s² al frenar
@export var turn_speed := 12.0       ## Qué tan rápido gira el cuerpo
## Multiplica la gravedad global (Configuración del proyecto → Física → 3D) solo para este personaje.
@export var gravity_multiplier := 1.0
## Combo aéreo: cada swing en el aire (acierte o no) lo deja suspendido lo que dura el swing,
## así que encadenar golpes lo mantiene arriba; al dejar de atacar cae con la gravedad.
## Un personaje levantado queda suspendido con cada golpe recibido durante el swing del atacante
## (+ este margen, para que llegue el siguiente golpe).
@export var air_hit_suspend_margin := 0.15
## Duración del swing actual (la fija AttackState; 1 s a velocidad base).
var swing_time := 1.0
## Velocidad vertical del salto normal (también define la altura segura de caída).
@export var jump_velocity := 5.0

@export_group("Daño de caída")
## Altura segura = esta cantidad de saltos normales (2 = el doble de la altura de un salto).
@export var fall_safe_jumps := 2.0
## Daño verdadero (ignora defensa) por cada metro que pase de la altura segura,
## como fracción de la vida máxima (0.1 = 10% por metro).
@export var fall_damage_per_meter := 0.1
## Segundos tendido tras una caída con daño (Derribo; + 0,5 s para levantarse).
@export var fall_knockdown_duration := 1.0
## Metros sobre la altura segura necesarios para quedar derribado (por debajo: solo daño).
@export var fall_knockdown_min_excess := 0.5

@export_group("Esquiva")
@export var dodge_speed := 9.0
@export var dodge_duration := 0.35
@export var dodge_recovery := 0.15
@export var iframe_start := 0.05
@export var iframe_duration := 0.25

@export_group("Costos de stamina")
@export var dodge_stamina_cost := 20.0
@export var dodge_cancel_extra_cost := 5.0      ## Extra por cancelar la recuperación de un ataque
@export var exhausted_speed_multiplier := 0.6   ## Velocidad al estar agotado

@export_group("Evasión (sin invencibilidad)")
@export var evade_duration := 0.2
@export var evade_recovery := 0.05
@export var evade_stamina_per_meter := 4.0   ## 10 de stamina por cada 2,5 m

@export_group("Bloqueo, postura y aturdimiento")
@export_range(0.0, 1.0) var block_stamina_regen_multiplier := 0.4   ## Regeneración de stamina al bloquear
@export var guard_break_duration := 1.2   ## Aturdido al romperse la guardia
## Retroceso al ser golpeado estando vulnerable. Debe durar al menos lo que el golpe
## golpe a velocidad base (1 s, igual para todas las armas) para que el atacante alcance a pegar otra vez.
@export var flinch_duration := 1.1
@export var flinch_knockback := 0.5   ## Metros que empuja cada retroceso
## Postura (fracción) a la que debe volver para dejar de estar vulnerable.
@export_range(0.0, 1.0) var vulnerable_recover_ratio := 0.5
## Multiplicador de la postura que se pierde al recibir daño, según lo que esté haciendo.
@export var posture_loss_attacking := 2.0   ## Atacando: se desgasta el doble
@export var posture_loss_blocking := 1.0    ## Bloqueando: normal
@export var posture_loss_idle := 1.5        ## Sin hacer ninguna acción (incluye caminar)
@export var posture_loss_airborne := 4.0    ## En el aire (no tiene dónde apoyarse): reemplaza a los demás
## Arco frontal (grados). Un golpe desde fuera de él (la espalda: los otros 220°) siempre
## provoca retroceso, sin importar la postura que le quede.
@export_range(0.0, 360.0) var front_arc_degrees := 140.0

@export_group("Muerte")
@export var respawn_delay := 3.0

## Estado al que se vuelve tras atacar, bloquear, esquivar o aturdirse.
## Mientras está provocado devuelve "Taunted" (todos los estados vuelven ahí).
var idle_state := &"Move":
	get:
		return &"Taunted" if is_taunted() else idle_state
## Quién lo provocó (Provocación) y hasta qué frame de física dura.
var taunt_source: Character
var _taunt_until_frame := 0
## Sin postura: puede actuar y bloquear, pero cada golpe que no bloquee le provoca un retroceso.
var is_vulnerable := false
## Color de los números del daño que recibe este personaje.
var received_damage_color := DamageNumber.COLOR_RECEIVED
## Destello del cuerpo al recibir un golpe (ver Mannequin.flash).
var hit_flash_color := Color(1.0, 0.95, 0.9)
var blocked_flash_color := Color(0.6, 0.8, 1.0)

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
## Quién participó en la pelea contra este personaje (reparte su experiencia al morir).
var contributions := ContributionTracker.new()
var _fall_knockdown := CrowdControl.new()   ## Derribo por caída (ver _ready)
var _fall_peak_y := NAN   ## Punto más alto desde que dejó el suelo (NAN = en el suelo)
var _air_attack_direction := Vector3.ZERO   ## Ver aim_attack()
var _suspend_left := 0.0   ## Tiempo que le queda suspendido en el aire (ver suspend_in_air)
var _spawn_transform: Transform3D

@onready var stats: StatsComponent = $StatsComponent
@onready var equipment: EquipmentComponent = $EquipmentComponent
@onready var abilities: AbilityComponent = $AbilityComponent   ## 4 activas (1-4) + 1 pasiva
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var state_machine: StateMachine = $StateMachine
@onready var body: Mannequin = $Visual/Body   ## Cuerpo humanoide: anima golpes, guardia y pasos
@onready var visual: Node3D = $Visual         ## Rota para mirar; el cuerpo físico no rota


func _ready() -> void:
	_spawn_transform = global_transform
	_fall_knockdown.type = CrowdControl.Type.KNOCKDOWN
	_fall_knockdown.duration = fall_knockdown_duration
	hurtbox.hit_received.connect(_on_hit_received)
	hurtbox.guard_broken.connect(_on_guard_broken)
	stats.poise.depleted.connect(_on_poise_broken)
	stats.poise.changed.connect(_on_poise_changed)
	stats.health.depleted.connect(_on_died)


# --- Intención (las subclases la definen) ------------------------------------

## Hacia dónde quiere moverse (Vector3.ZERO = quieto).
func get_move_direction() -> Vector3:
	return Vector3.ZERO


## ¿Avanza al golpear? (El jugador solo si se está moviendo.)
func wants_attack_lunge() -> bool:
	return true


## Hacia dónde salen sus golpes.
func get_attack_direction() -> Vector3:
	return get_facing_direction()


## Hacia dónde va el golpe. En el suelo cada golpe apunta de nuevo; en el aire queda fijada
## la dirección del primero hasta volver a tocar el suelo (no hay dónde apoyarse para girar).
func aim_attack() -> Vector3:
	if is_on_floor():
		return get_attack_direction()
	if _air_attack_direction == Vector3.ZERO:
		_air_attack_direction = get_attack_direction()
	return _air_attack_direction


## ¿Ya golpeó en este salto? Entonces no puede girar hasta caer.
func is_air_attack_locked() -> bool:
	return _air_attack_direction != Vector3.ZERO


## ¿Quiere seguir bloqueando?
func wants_block() -> bool:
	return false


# --- Consultas ---------------------------------------------------------------

func can_afford(stamina_cost: float) -> bool:
	return stats.can_pay_stamina(stamina_cost)


## Multiplicador de velocidad: Destreza (con los puntos del equipo) × efectos activos.
func get_speed_multiplier() -> float:
	return stats.attributes.move_speed_multiplier() * stats.effects.move_speed_multiplier()


## Multiplicador de velocidad de ataque: Destreza × efectos activos (Frenesí, Flujo).
func get_attack_speed_multiplier() -> float:
	return stats.attributes.attack_speed_multiplier() * stats.effects.attack_speed_multiplier()


## Distancia de la evasión (Destreza).
func get_evade_distance() -> float:
	return stats.attributes.evade_distance()


## Costo de evadir: proporcional a la distancia.
## Efectos (Danza esquiva) y la pasiva (Pies ligeros) lo pueden bajar.
func get_evade_cost() -> float:
	var passive := PassiveAbility.of(self)
	return get_evade_distance() * evade_stamina_per_meter \
			* stats.effects.evade_cost_multiplier() * (passive.evade_cost_multiplier() if passive else 1.0)


## Hacia dónde evade. Por defecto, hacia atrás (las subclases pueden cambiarlo).
func get_evade_direction() -> Vector3:
	return -get_facing_direction()


## Cuánto se multiplica la pérdida de postura de un golpe según el estado actual.
func get_posture_loss_multiplier() -> float:
	if not is_on_floor():
		return posture_loss_airborne
	if is_in_state(&"Attack"):
		return posture_loss_attacking
	if is_in_state(&"Block"):
		return posture_loss_blocking
	return posture_loss_idle


## Bloquear depende solo de la stamina (y de tener los pies en el suelo), no de la postura.
func can_block() -> bool:
	return not stats.stamina.is_depleted() and is_on_floor()


## Combos armados por el jugador con golpes sueltos (null = los básicos de cada arma).
var combo_loadout: ComboLoadout


## Golpes del ataque según lo que hay en cada mano (ver ComboSequence).
## Sin ningún arma se usan los puños.
func get_combo_steps() -> Array[Dictionary]:
	var off := equipment.get_item(EquipmentSlot.Slot.OFF_HAND) as HandItemData
	if not equipment.has_any_weapon():
		return ComboSequence.build_unarmed(equipment.unarmed_weapon, off, combo_loadout)
	var main := equipment.get_item(EquipmentSlot.Slot.MAIN_HAND) as WeaponData
	return ComboSequence.build(main, off, combo_loadout)


## ¿Hay golpes disponibles (armas o puños) y alcanza la stamina para el primero?
func can_start_attack() -> bool:
	if stats.effects.is_disarmed():
		return false
	var steps := get_combo_steps()
	return not steps.is_empty() and can_afford(get_attack_cost())


## Costo de stamina de un golpe = daño final que saldría (ataque base × efectos activos,
## p. ej. Furia +30% = golpes 30% más caros). Sin crítico: se paga al lanzarlo, acierte o no.
func get_attack_cost() -> float:
	return stats.get_attack_power() * stats.effects.damage_multiplier()


## Costo de esquivar.
func get_dodge_cost() -> float:
	return dodge_stamina_cost


## Hacia dónde mira el cuerpo (el frente es -Z).
func get_facing_direction() -> Vector3:
	var forward := -visual.global_basis.z
	forward.y = 0.0
	return forward.normalized()


func is_in_state(state_name: StringName) -> bool:
	return state_machine.current_state != null and state_machine.current_state.name == state_name


func is_dead() -> bool:
	return stats.is_dead()


## Inmovilización: no camina, salta, esquiva, evade ni usa habilidades de movimiento.
func is_rooted() -> bool:
	return stats.effects.is_rooted()


## Ceguera: ¿sus golpes fallan siempre? (la IA sí; el jugador ve la pantalla oscura)
func misses_while_blinded() -> bool:
	return true


## ¿Está provocado? (dura hasta su frame límite y mientras el lanzador siga vivo)
func is_taunted() -> bool:
	return taunt_source != null and is_instance_valid(taunt_source) and not taunt_source.is_dead() \
			and Engine.get_physics_frames() < _taunt_until_frame


## Dirección horizontal hacia quien lo provocó (Vector3.ZERO si no está provocado).
func taunt_direction() -> Vector3:
	if not is_taunted():
		return Vector3.ZERO
	var direction := taunt_source.global_position - global_position
	direction.y = 0.0
	return direction.normalized()


# --- Acciones ----------------------------------------------------------------

func apply_gravity(delta: float) -> void:
	_track_fall()
	if is_on_floor():
		_suspend_left = 0.0
		_air_attack_direction = Vector3.ZERO
	elif _suspend_left > 0.0:
		_suspend_left -= delta
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * gravity_multiplier * delta


## Altura de un salto normal (m): v² / 2g.
func jump_height() -> float:
	return jump_velocity * jump_velocity / (2.0 * gravity_strength())


## Altura de caída que no hace daño.
func fall_safe_height() -> float:
	return jump_height() * fall_safe_jumps


## Registra el punto más alto en el aire; al tocar el suelo aplica el daño de caída.
## Se mide en metros (no en segundos) para que el combo aéreo, que suspende en el
## aire sin ganar altura, no cuente como caída.
func _track_fall() -> void:
	if not is_on_floor():
		_fall_peak_y = global_position.y if is_nan(_fall_peak_y) else maxf(_fall_peak_y, global_position.y)
		return
	if is_nan(_fall_peak_y):
		return
	var excess := _fall_peak_y - global_position.y - fall_safe_height()
	_fall_peak_y = NAN
	if excess > 0.0 and not is_dead():
		_apply_fall_damage(excess * fall_damage_per_meter * stats.health.maximum,
				excess >= fall_knockdown_min_excess)


## Daño verdadero: va directo a la vida (sin defensa, escudos ni postura).
## Si sobrevive y 'knockdown', queda derribado (sin lanzador: Rencor base; su tenacidad lo acorta).
func _apply_fall_damage(damage: float, knockdown: bool) -> void:
	stats.mark_in_combat()
	stats.health.reduce(damage)
	DamageNumber.spawn(get_parent(), global_position + Vector3.UP * 2.0, damage, received_damage_color)
	if knockdown and not is_dead():
		apply_crowd_control(_fall_knockdown, null)


## Suspende al personaje en el aire (sin caer ni desplazarse) durante 'duration'.
## No hace nada en el suelo.
func suspend_in_air(duration: float) -> void:
	if is_on_floor():
		return
	_suspend_left = duration
	velocity = Vector3.ZERO


## Gravedad de este personaje (m/s²).
func gravity_strength() -> float:
	return _gravity * gravity_multiplier


func is_suspended() -> bool:
	return _suspend_left > 0.0


## Acelera (o frena) la velocidad horizontal hacia direction * speed.
func accelerate_towards(direction: Vector3, speed: float, delta: float) -> void:
	var rate := acceleration if direction != Vector3.ZERO else deceleration
	var horizontal := Vector2(velocity.x, velocity.z)
	var target := Vector2(direction.x, direction.z) * speed
	horizontal = horizontal.move_toward(target, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y


## Gira el cuerpo suavemente hacia la dirección.
func face_direction(direction: Vector3, delta: float) -> void:
	if direction == Vector3.ZERO:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, turn_speed * delta)


## Gira el cuerpo de inmediato (al iniciar un ataque).
func snap_facing(direction: Vector3) -> void:
	if direction != Vector3.ZERO:
		visual.rotation.y = atan2(-direction.x, -direction.z)


## Brazos en guardia (ambos antebrazos al frente).
func set_block_pose(active: bool) -> void:
	body.set_guard(active)


## Vuelve al punto de inicio con todo restaurado (lo llama el estado Dead).
## Lanza la habilidad activa del espacio (0-3) si se puede. Devuelve true si empezó.
## Se llama desde un estado libre (Move en el jugador, la IA en los enemigos).
func try_use_ability(slot: int) -> bool:
	if not abilities.can_use(slot):
		return false
	state_machine.transition_to(&"Cast", {"slot": slot})
	return true


func respawn() -> void:
	body.model.stop_action()
	contributions.clear()
	_fall_peak_y = NAN
	taunt_source = null
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	visual.rotation = Vector3.ZERO
	stats.health.refill()
	stats.stamina.refill()
	stats.poise.refill()
	hurtbox.invulnerable = false
	_set_vulnerable(false)
	state_machine.transition_to(idle_state)


# --- Señales -----------------------------------------------------------------

## Muestra el daño recibido (o "BLOQUEADO"). Si queda sin postura (incluido el golpe
## que la rompe) y no lo bloqueó, provoca el retroceso.
func _on_hit_received(info: DamageInfo, source: Node3D, damage: float, blocked: bool) -> void:
	var position_above := global_position + Vector3.UP * 2.0
	body.flash(blocked_flash_color if blocked else hit_flash_color)
	if blocked and damage < 0.5:
		DamageNumber.spawn_text(get_parent(), position_above, "BLOQUEADO", Color(0.75, 0.85, 1.0))
	else:
		DamageNumber.spawn(get_parent(), position_above, damage, received_damage_color, info.is_critical)

	_record_contribution(info, source, blocked)

	# Levantado: cada golpe lo mantiene suspendido. Levantado o derribado: el retroceso no lo saca.
	if is_in_state(&"Launched"):
		body.model.play_air_hit()
		var attacker_swing: float = source.swing_time if source is Character else 1.0
		suspend_in_air(attacker_swing + air_hit_suspend_margin)
		return
	if is_in_state(&"Knockdown") or is_in_state(&"Displaced"):
		return
	# Dormido: el golpe lo despierta (y luego se resuelve como cualquier golpe).
	if is_in_state(&"Asleep"):
		state_machine.transition_to(idle_state)

	# Control de un golpe de combo (p. ej. Repulsión del remate): solo sin postura y sin bloqueo.
	var combo_control := info.attack.crowd_control if info.attack else null
	if combo_control and is_vulnerable and not blocked and apply_crowd_control(combo_control, source):
		return

	var from_behind := not hurtbox.is_within_front_arc(source, front_arc_degrees)
	if (is_vulnerable and not blocked) or from_behind or info.force_flinch:
		force_flinch(source)


## Retroceso inmediato (sin acciones durante flinch_duration), empujado lejos de 'source'.
## Lo usan los golpes recibidos y habilidades como Grito de guerra.
## Un efecto activo (Inamovible) lo evita.
func force_flinch(source: Node3D) -> void:
	if not is_dead() and not stats.effects.prevents_flinch():
		state_machine.transition_to(&"Flinch", {"duration": flinch_duration, "from": source})


## Aplica un control de masas lanzado por 'source' (su Rencor escala la potencia; la
## tenacidad de este personaje reduce la duración). Devuelve true si se aplicó.
func apply_crowd_control(control: CrowdControl, source: Node3D) -> bool:
	if is_dead() or control == null:
		return false
	var spite := 10.0
	if source and source.get("stats") is StatsComponent:
		spite = source.stats.attributes.spite()
	var duration := control.effective_duration(spite, stats.attributes.tenacity())
	match control.type:
		CrowdControl.Type.STUN:
			state_machine.transition_to(&"Stagger", {"duration": duration})
		CrowdControl.Type.FLINCH:
			force_flinch(source)
		CrowdControl.Type.LAUNCH:
			state_machine.transition_to(&"Launched", {"air_time": duration})
		CrowdControl.Type.KNOCKDOWN:
			state_machine.transition_to(&"Knockdown", {"duration": duration})
		CrowdControl.Type.SLEEP:
			state_machine.transition_to(&"Asleep", {"duration": duration})
		CrowdControl.Type.TAUNT:
			if not source is Character:
				return false
			taunt_source = source
			_taunt_until_frame = Engine.get_physics_frames() \
					+ ceili(duration * Engine.physics_ticks_per_second)
			state_machine.transition_to(&"Taunted")
		CrowdControl.Type.FEAR:
			state_machine.transition_to(&"Feared", {"duration": duration, "from": source})
		CrowdControl.Type.SLOW, CrowdControl.Type.ROOT, CrowdControl.Type.SILENCE, \
				CrowdControl.Type.DISARM, CrowdControl.Type.BLIND:
			# Suaves: efecto temporal. Rencor escala el % (Ralentización); la duración ya lo incluye.
			stats.effects.apply(control.status_effect(), spite, source, duration)
			if control.type == CrowdControl.Type.BLIND:
				force_flinch(source)
			elif control.type == CrowdControl.Type.DISARM and is_in_state(&"Block"):
				state_machine.transition_to(idle_state)   # vuelve a bloquear, pero con los brazos
		CrowdControl.Type.KNOCKBACK, CrowdControl.Type.PULL:
			state_machine.transition_to(&"Displaced", {"duration": duration, "from": source,
					"distance": control.effective_strength(spite),
					"pull": control.type == CrowdControl.Type.PULL})
		_:
			push_warning("Control de masas aún no implementado: %s" % CrowdControl.Type.keys()[control.type])
			return false
	return true


func _on_guard_broken() -> void:
	if is_dead():
		return
	DamageNumber.spawn_text(get_parent(), global_position + Vector3.UP * 2.3, "¡GUARDIA ROTA!", Color(1.0, 0.6, 0.2))
	state_machine.transition_to(&"Stagger", {"duration": guard_break_duration})


## Postura en 0: queda vulnerable. El golpe que la rompe y cada golpe siguiente sin
## bloquear provocan retroceso; perderla sin recibir un golpe no lo provoca.
func _on_poise_broken() -> void:
	if is_dead():
		return
	_set_vulnerable(true)
	DamageNumber.spawn_text(get_parent(), global_position + Vector3.UP * 2.3, "¡VULNERABLE!", Color(1.0, 0.45, 0.8))


func _on_poise_changed(current: float, maximum: float) -> void:
	var passive := PassiveAbility.of(self)
	var ratio := vulnerable_recover_ratio
	if passive and passive.vulnerable_recover_ratio() >= 0.0:   # Inquebrantable
		ratio = passive.vulnerable_recover_ratio()
	if is_vulnerable and current >= maximum * ratio:
		_set_vulnerable(false)


func _set_vulnerable(value: bool) -> void:
	if is_vulnerable == value:
		return
	is_vulnerable = value
	vulnerable_changed.emit(value)


func _on_died() -> void:
	_reward_experience()
	state_machine.transition_to(&"Dead")


# --- Experiencia -------------------------------------------------------------

## Nivel del personaje (solo el jugador lo tiene; los monstruos no suben de nivel).
var progression: CharacterLevel


## Experiencia que da al ser derrotado (0 = ninguna). Los monstruos la definen por su rango.
func experience_reward() -> float:
	return 0.0


## Participación: el atacante suma el golpe a su arma en el registro de esta víctima;
## esta víctima suma su defensa (pieza que bloqueó o armaduras) en el registro del atacante.
## Se usa el ataque entrante (antes de defensas) para que bloquear del todo también cuente.
func _record_contribution(info: DamageInfo, source: Node3D, blocked: bool) -> void:
	if not source is Character:
		return
	contributions.record(source, info.item_slot, info.amount)
	var defense_slot := equipment.get_block_slot() if blocked else ContributionTracker.ARMOR
	source.contributions.record(self, defense_slot, info.amount)


func _reward_experience() -> void:
	var shares := contributions.distribute(experience_reward())
	for participant in shares:
		var total := 0.0
		for slot in shares[participant]:
			participant.equipment.add_experience(slot, shares[participant][slot])
			total += shares[participant][slot]
		# El personaje recibe su parte completa, aparte del equipo (no se divide con él).
		if participant.progression:
			participant.progression.add_experience(total)
	contributions.clear()
