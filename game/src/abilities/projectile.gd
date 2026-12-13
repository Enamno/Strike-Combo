## Proyectil en línea recta (Cuchillo arrojadizo). Lo crea ProjectileAbility.
## Golpea al primer hurtbox ajeno que toca y desaparece; también al chocar con el
## escenario (capa "world") o al llegar a su alcance.
class_name Projectile
extends Node3D

const WORLD_LAYER := 1

var ability: ProjectileAbility
var caster: Character
var direction := Vector3.FORWARD
var _travelled := 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(caster):
		queue_free()
		return
	var step := ability.speed * delta
	var from := global_position
	var to := from + direction * step
	var space := get_world_3d().direct_space_state

	var target := _find_hurtbox(space, to)
	if target:
		ability.hit(caster, target)
		queue_free()
		return
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER))
	_travelled += step
	if not wall.is_empty() or _travelled >= ability.max_range:
		queue_free()
		return
	global_position = to


func _find_hurtbox(space: PhysicsDirectSpaceState3D, at: Vector3) -> Hurtbox:
	var shape := SphereShape3D.new()
	shape.radius = ability.projectile_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, at)
	query.collision_mask = Hurtbox.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit in space.intersect_shape(query, 8):
		var hurtbox := hit.collider as Hurtbox
		if hurtbox and hurtbox != caster.hurtbox:
			return hurtbox
	return null
