## Zona que HACE daño. Solo está activa durante la fase activa de un ataque
## y golpea a cada Hurtbox una sola vez por activación.
##
## No usa la señal area_entered: llega 1-2 frames tarde y con ataques rápidos
## (fase activa de ~2 frames) se perdían golpes. En su lugar consulta directamente
## qué Hurtbox toca en cada frame activo, incluido el punto intermedio entre frames
## para que un arma rápida no "salte" por encima de un cuerpo delgado.
class_name Hitbox
extends Area3D

signal hit_landed(hurtbox: Hurtbox, info: DamageInfo)

const MAX_RESULTS := 16

## Personaje que ataca; sus propias hurtboxes se ignoran.
var source: Node3D
## Estadísticas del atacante: de ahí sale el daño (atributos).
var attacker: StatsComponent
## Espacio del arma que lleva esta hitbox (participación para la experiencia de la pieza).
var item_slot := -1

var _attack: AttackData
var _already_hit: Array[Hurtbox] = []
var _shapes: Array[CollisionShape3D] = []
var _previous: Dictionary = {}   ## CollisionShape3D -> Transform3D del frame anterior
var _query := PhysicsShapeQueryParameters3D.new()


func _init() -> void:
	collision_layer = 0
	collision_mask = Hurtbox.LAYER
	monitorable = false
	monitoring = false
	_query.collide_with_areas = true
	_query.collide_with_bodies = false


func _ready() -> void:
	for child in get_children():
		if child is CollisionShape3D and child.shape:
			_shapes.append(child)


func activate(attack: AttackData) -> void:
	_attack = attack
	_already_hit.clear()
	_previous.clear()
	_scan()


func deactivate() -> void:
	if _attack:
		_scan()   # última posición antes de apagarse
	_attack = null
	_previous.clear()


func _physics_process(_delta: float) -> void:
	if _attack:
		_scan()


## Busca Hurtboxes en la posición actual y en la intermedia desde el frame anterior.
func _scan() -> void:
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	_query.collision_mask = collision_mask
	for shape_node in _shapes:
		var current := shape_node.global_transform
		var poses: Array[Transform3D] = [current]
		if _previous.has(shape_node):
			poses.append(_previous[shape_node].interpolate_with(current, 0.5))
		_previous[shape_node] = current
		_query.shape = shape_node.shape
		for pose in poses:
			_query.transform = pose
			for result in space.intersect_shape(_query, MAX_RESULTS):
				_try_hit(result.collider as Hurtbox)
				if _attack == null:   # el golpe pudo terminar el ataque (p. ej. al matar)
					return


func _try_hit(hurtbox: Hurtbox) -> void:
	if hurtbox == null or _attack == null:
		return
	if hurtbox.owner == source or hurtbox in _already_hit:
		return

	_already_hit.append(hurtbox)
	# Ceguera: el golpe de la IA falla (el jugador ciego sí acierta: ve la pantalla oscura)
	if source is Character and source.stats.effects.is_blinded() and source.misses_while_blinded():
		DamageNumber.spawn_text(hurtbox.owner.get_parent(), hurtbox.global_position + Vector3.UP * 1.5,
				"FALLO", Color(0.8, 0.8, 0.8))
		return
	# Se resuelve al golpear: al equipar el arma en _ready el personaje aún no tiene 'stats'
	if attacker == null and source:
		attacker = source.get("stats") as StatsComponent
	var info := attacker.roll_damage(_attack) if attacker \
		else DamageInfo.create(_attack, Attributes.new().physical_damage())
	info.item_slot = item_slot
	if hurtbox.receive_hit(info, source):
		hit_landed.emit(hurtbox, info)
