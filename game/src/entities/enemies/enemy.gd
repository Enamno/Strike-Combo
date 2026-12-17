## Enemigo con IA táctica. Usa las mismas reglas que el jugador (stamina, combos,
## bloqueo, postura, peso), así que también se cansa y queda expuesto.
##
## Comportamiento (ver states/):
##   Chase   -> se acerca y ataca con combos de 1 a max_combo_hits golpes.
##   Recover -> con poca stamina se aleja rodeando al jugador hasta recuperarse.
##   Reacción -> cuando el jugador ataca cerca, tras 'reaction_time' puede bloquear o esquivar.
##
## Los estados escriben la intención (move_intent, block_intent, planned_hits);
## los estados compartidos la leen a través de get_move_direction() y wants_block().
class_name Enemy
extends Character

@export var display_name := "Bandido"
## Rango: define la experiencia que da al ser derrotado (ver MonsterRank).
@export var rank := MonsterRank.Rank.COMMON

@export_group("IA")
@export var detection_range := 9.0        ## Distancia a la que nota al jugador
@export var attack_range := 1.9           ## Distancia para empezar a atacar
@export var keep_distance := 4.0          ## Distancia que mantiene mientras se recupera
@export var max_combo_hits := 3
@export var attack_cooldown := Vector2(0.6, 1.4)   ## Pausa aleatoria (mín, máx) entre ataques
@export_range(0.0, 1.0) var recover_below_stamina := 0.35   ## Se aleja a recuperar bajo este %
@export_range(0.0, 1.0) var resume_above_stamina := 0.8     ## Vuelve a atacar sobre este %

@export_group("Reacciones")
@export var reaction_time := 0.25         ## Segundos que tarda en reaccionar a un ataque
@export_range(0.0, 1.0) var block_chance := 0.5
@export_range(0.0, 1.0) var dodge_chance := 0.2
@export var block_release_delay := 0.3    ## Sigue bloqueando un poco tras el ataque del jugador

## Intención escrita por los estados de IA.
var move_intent := Vector3.ZERO
var block_intent := false
var planned_hits := 1

var target: Character
## Si se asigna, pelea contra este personaje en vez de buscar al jugador
## (duelos IA contra IA, ej. tests/sim/balance_duel.gd).
var forced_target: Character

var _attack_cooldown_left := 0.0
var _reaction_timer := -1.0
var _block_release_timer := -1.0

@onready var _status_label: Label3D = $StatusLabel


func _ready() -> void:
	super()
	idle_state = &"Chase"
	received_damage_color = DamageNumber.COLOR_DEALT   # daño que hace el jugador
	add_to_group(&"enemies")


func _physics_process(delta: float) -> void:
	_acquire_target()
	_attack_cooldown_left -= delta
	_update_reactions(delta)
	_update_label()


# --- Intención (desde la IA) -------------------------------------------------

func get_move_direction() -> Vector3:
	return move_intent


func get_attack_direction() -> Vector3:
	if is_taunted():
		return taunt_direction()
	return direction_to_target() if target else get_facing_direction()


func wants_block() -> bool:
	return block_intent


# --- Percepción --------------------------------------------------------------

func has_target_in_sight() -> bool:
	return target != null and not target.is_dead() and distance_to_target() <= detection_range


func distance_to_target() -> float:
	return global_position.distance_to(target.global_position) if target else INF


## Dirección horizontal hacia el jugador.
func direction_to_target() -> Vector3:
	if target == null:
		return Vector3.ZERO
	var direction := target.global_position - global_position
	direction.y = 0.0
	return direction.normalized()


func get_stamina_ratio() -> float:
	return stats.stamina.current / stats.stamina.maximum


func should_recover() -> bool:
	return stats.stamina.is_exhausted or get_stamina_ratio() < recover_below_stamina


func is_attack_ready() -> bool:
	return _attack_cooldown_left <= 0.0 and can_start_attack()


## Elige cuántos golpes del combo usará el próximo ataque.
func plan_attack() -> void:
	planned_hits = randi_range(1, max_combo_hits)


## Pausa antes del siguiente ataque (la llama EnemyAttackState al terminar).
func start_attack_cooldown() -> void:
	_attack_cooldown_left = randf_range(attack_cooldown.x, attack_cooldown.y)


## Velocidad al caminar (más lento si está agotado o carga mucho peso).
func get_walk_speed() -> float:
	var speed := walk_speed
	if stats.stamina.is_exhausted:
		speed *= exhausted_speed_multiplier
	return speed * get_speed_multiplier()


# --- Muerte ------------------------------------------------------------------

func respawn() -> void:
	move_intent = Vector3.ZERO
	block_intent = false
	_reaction_timer = -1.0
	super()


# --- Interno -----------------------------------------------------------------

func _acquire_target() -> void:
	var player: Character = forced_target if forced_target \
		else (get_tree().get_first_node_in_group(&"player") as Player)
	if player == target:
		return
	if target and target.state_machine.state_changed.is_connected(_on_target_state_changed):
		target.state_machine.state_changed.disconnect(_on_target_state_changed)
	target = player
	if target:
		target.state_machine.state_changed.connect(_on_target_state_changed)


## El jugador empezó a atacar cerca: reaccionará tras 'reaction_time'.
func _on_target_state_changed(_previous: StringName, current: StringName) -> void:
	if current == &"Attack" and distance_to_target() <= attack_range + 1.5:
		_reaction_timer = reaction_time


func _update_reactions(delta: float) -> void:
	if _reaction_timer >= 0.0:
		_reaction_timer -= delta
		if _reaction_timer < 0.0:
			_react_to_attack()

	# Suelta el bloqueo un poco después de que el jugador deja de atacar.
	if block_intent and (target == null or not target.is_in_state(&"Attack")):
		if _block_release_timer < 0.0:
			_block_release_timer = block_release_delay
		_block_release_timer -= delta
		if _block_release_timer <= 0.0:
			block_intent = false
			_block_release_timer = -1.0
	else:
		_block_release_timer = -1.0


## Solo reacciona si está libre (persiguiendo o recuperándose), no a mitad de su propio ataque.
func _react_to_attack() -> void:
	if not (is_in_state(&"Chase") or is_in_state(&"Recover")) or not is_on_floor():
		return
	if randf() < block_chance and get_stamina_ratio() > 0.25 and can_block():
		move_intent = Vector3.ZERO
		block_intent = true
		state_machine.transition_to(&"Block")
	elif randf() < dodge_chance and not is_rooted() and can_afford(get_dodge_cost()):
		move_intent = -direction_to_target()   # esquiva hacia atrás
		state_machine.transition_to(&"Dodge")


func _update_label() -> void:
	var text := "%s  %d / %d" % [display_name, ceili(stats.health.current), stats.health.maximum]
	if is_dead():
		text = "%s\nDERROTADO" % display_name
	elif stats.stamina.is_exhausted:
		text += "\n¡AGOTADO!"   # señal de que está expuesto
	elif is_in_state(&"Stagger"):
		text += "\n¡ATURDIDO!"
	elif is_in_state(&"Asleep"):
		text += "\nDORMIDO"
	elif is_in_state(&"Feared"):
		text += "\n¡ASUSTADO!"
	elif is_taunted():
		text += "\n¡PROVOCADO!"
	elif is_vulnerable:
		text += "\n¡VULNERABLE!"
	_status_label.text = text


func experience_reward() -> float:
	return MonsterRank.experience(rank)
