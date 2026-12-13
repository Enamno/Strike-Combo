## Carga de una ChargeAbility (Embestida). msg: { "ability": ChargeAbility }
##
## Avanza en línea recta hacia donde apuntaba al lanzarla (o hacia atrás) hasta recorrer la distancia
## o chocar con el primer enemigo (lo golpea y se detiene). Un retroceso la interrumpe
## (reglas normales de postura).
class_name ChargeState
extends CharacterState

var _ability: ChargeAbility
var _direction := Vector3.ZERO
var _remaining := 0.0


func enter(msg: Dictionary = {}) -> void:
	_ability = msg.get("ability") as ChargeAbility
	if _ability == null:
		state_machine.transition_to.call_deferred(character.idle_state)
		return
	_direction = character.get_attack_direction()
	_direction.y = 0.0
	_direction = _direction.normalized()
	_remaining = _ability.get_distance(character.stats.attributes)
	character.snap_facing(_direction)   # sigue mirando al frente aunque salte hacia atrás
	if _ability.backwards:
		_direction = -_direction


func physics_update(delta: float) -> void:
	if _ability == null:
		return
	var target := _find_target() if _ability.hits_on_contact else null
	if target or _remaining <= 0.0:
		if target:
			_ability.hit(character, target)
		_stop()
		return

	var step := minf(_ability.speed * delta, _remaining)
	_remaining -= step
	character.velocity.x = _direction.x * step / delta
	character.velocity.z = _direction.z * step / delta
	character.apply_gravity(delta)
	var before := character.global_position
	character.move_and_slide()
	# Chocó contra una pared: termina
	if character.global_position.distance_to(before) < step * 0.2:
		_stop()


func _stop() -> void:
	_ability = null
	character.velocity.x = 0.0
	character.velocity.z = 0.0
	if character.is_in_state(&"Charge"):   # el golpe puede haber cambiado el estado
		state_machine.transition_to(character.idle_state)


## Primer hurtbox ajeno justo delante.
func _find_target() -> Hurtbox:
	var shape := SphereShape3D.new()
	shape.radius = _ability.hit_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, character.global_position + _direction * 0.6 + Vector3.UP)
	query.collision_mask = Hurtbox.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in character.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var hurtbox := hit.collider as Hurtbox
		if hurtbox and hurtbox != character.hurtbox:
			return hurtbox
	return null
