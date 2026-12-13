## Proyectil en línea recta. Lo crea ProjectileAbility.
## - Normal: golpea al primer hurtbox ajeno que toca y desaparece.
## - pierce: atraviesa (golpea a cada uno una vez) hasta el alcance o una pared.
## - explosion_radius: al terminar (enemigo, pared o alcance) explota y daña a todos alrededor.
## - instant: recorre todo el alcance en el mismo frame (Rayo).
class_name Projectile
extends Node3D

const WORLD_LAYER := 1
const INSTANT_STEP := 0.5   ## Metros por paso cuando es instantáneo

var ability: ProjectileAbility
var caster: Character
var direction := Vector3.FORWARD
var _travelled := 0.0
var _already_hit: Array[Hurtbox] = []


func _physics_process(delta: float) -> void:
	if not is_instance_valid(caster):
		queue_free()
		return
	if ability.instant:
		var start := global_position
		while is_inside_tree() and not is_queued_for_deletion():
			_advance(INSTANT_STEP)
		_spawn_beam(start, global_position)
		return
	_advance(ability.speed * delta)


## Avanza 'step' metros; termina (y explota si corresponde) al chocar o llegar al alcance.
func _advance(step: float) -> void:
	var from := global_position
	var to := from + direction * step
	var space := get_world_3d().direct_space_state

	for target in _find_hurtboxes(space, to):
		_already_hit.append(target)
		if ability.explosion_radius > 0.0:   # la explosión golpea a todos, este incluido
			_finish(to)
			return
		ability.hit(caster, target)
		if not ability.pierce:
			_finish(to)
			return
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER))
	_travelled += step
	if not wall.is_empty():
		_finish(wall.position)
	elif _travelled >= ability.max_range:
		_finish(to)
	else:
		global_position = to


func _finish(at: Vector3) -> void:
	global_position = at
	if ability.explosion_radius > 0.0:
		_explode(at)
	queue_free()


func _explode(at: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	for target in _query(space, at, ability.explosion_radius):
		ability.hit(caster, target)
	_spawn_flash(at)


## Hurtboxes ajenos que toca en 'at' y que aún no golpeó.
func _find_hurtboxes(space: PhysicsDirectSpaceState3D, at: Vector3) -> Array[Hurtbox]:
	var result: Array[Hurtbox] = []
	for hurtbox in _query(space, at, ability.projectile_radius):
		if not hurtbox in _already_hit:
			result.append(hurtbox)
	return result


func _query(space: PhysicsDirectSpaceState3D, at: Vector3, radius: float) -> Array[Hurtbox]:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, at)
	query.collision_mask = Hurtbox.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var result: Array[Hurtbox] = []
	for hit in space.intersect_shape(query, 16):
		var hurtbox := hit.collider as Hurtbox
		if hurtbox and hurtbox != caster.hurtbox:
			result.append(hurtbox)
	return result


## Destello provisorio de la explosión.
func _spawn_flash(at: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = ability.explosion_radius
	mesh.height = ability.explosion_radius * 2.0
	var flash := _temporary_mesh(mesh)
	flash.global_position = at
	flash.scale = Vector3.ONE * 0.3
	var tween := flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE, 0.15)
	tween.parallel().tween_property(mesh.material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)


## Línea provisoria del Rayo, de 'from' a 'to'.
func _spawn_beam(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.01:
		return
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 0.08, length)
	var beam := _temporary_mesh(mesh)
	beam.global_position = (from + to) * 0.5
	beam.look_at(to)
	var tween := beam.create_tween()
	tween.tween_property(mesh.material, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(beam.queue_free)


func _temporary_mesh(mesh: PrimitiveMesh) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(ability.color, 0.6)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	get_parent().add_child(instance)
	return instance
