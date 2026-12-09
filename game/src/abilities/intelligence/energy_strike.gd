## Golpe de energía (habilidad de prueba): daño mágico a todo lo que esté justo enfrente.
## Daño = daño mágico (Inteligencia) × power_multiplier, contra la defensa mágica del objetivo.
class_name EnergyStrike
extends AbilityData

@export_group("Efecto")
@export var power_multiplier := 1.0
@export var reach := 1.6      ## Metros hacia adelante del centro del área
@export var radius := 1.2     ## Radio del área


func activate(caster: Character) -> void:
	var direction := caster.get_attack_direction()
	direction.y = 0.0
	direction = direction.normalized()
	var center := caster.global_position + direction * reach + Vector3.UP * 1.0

	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = Hurtbox.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false

	for hit in caster.get_world_3d().direct_space_state.intersect_shape(query, 16):
		var hurtbox := hit.collider as Hurtbox
		if hurtbox and hurtbox != caster.hurtbox:
			hurtbox.receive_hit(caster.stats.roll_magic_damage(power_multiplier), caster)

	_spawn_flash(caster, center)


## Destello provisorio: esfera azul que se expande y desaparece.
func _spawn_flash(caster: Character, center: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.6, 1.0, 0.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var flash := MeshInstance3D.new()
	flash.mesh = mesh
	caster.get_parent().add_child(flash)
	flash.global_position = center
	flash.scale = Vector3.ONE * 0.3
	var tween := flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE, 0.15)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)
