## Habilidad de golpe en área: afecta a todo lo que esté dentro de una esfera
## (opcionalmente solo dentro de un arco al frente). Base de Golpe aplastante, Torbellino,
## Golpe al suelo, Grito de guerra y Golpe de energía: cada una es un .tres con sus números.
##
## Sin daño base: el daño es offense_percent (grupo Balance) del daño del personaje.
## Daño físico = ataque base (daño físico + bono del arma, puede ser crítico) × offense_percent / 100.
## Daño mágico = daño mágico (Inteligencia) × offense_percent / 100.
## En la descripción, {daño} muestra el valor real (ver AbilityData.describe).
## Sin daño = solo efectos (p. ej. retroceso del Grito de guerra).
@tool
class_name AreaAbility
extends AbilityData

enum DamageKind { PHYSICAL, MAGIC, NONE }

@export_group("Efecto")
@export var damage_kind := DamageKind.PHYSICAL
@export var posture_multiplier := 1.0   ## × la postura que quita el golpe
@export var force_flinch := false       ## Retroceso aunque el objetivo tenga postura

@export_group("Área")
@export var offset := 0.0               ## Metros hacia adelante del centro (0 = alrededor del personaje)
@export var radius := 2.0
@export_range(1.0, 360.0) var arc_degrees := 360.0   ## Arco al frente; 360 = en todas direcciones
@export var max_targets := 0            ## 0 = todos los que alcance; 1 = solo el más cercano
@export var flash_color := Color(1.0, 0.75, 0.3, 0.5)


## Fracción del daño del personaje que hace (120% = 1,2).
func damage_scale() -> float:
	return offense_percent / 100.0


func get_scaled_values(stats: StatsComponent, weapon_bonus: float) -> Dictionary:
	match damage_kind:
		DamageKind.PHYSICAL:
			return {"daño": [stats.get_attack_power(weapon_bonus) * damage_scale(), offense_percent, "daño físico"]}
		DamageKind.MAGIC:
			return {"daño": [stats.attributes.magic_damage() * damage_scale(), offense_percent, "daño mágico"]}
	return {}


func activate(caster: Character) -> void:
	var direction := caster.get_attack_direction()
	direction.y = 0.0
	direction = direction.normalized()
	for target in find_targets(caster, direction):
		_hit(caster, target)
	_spawn_flash(caster, direction)


## Hurtboxes alcanzados (sin el propio), del más cercano al más lejano.
func find_targets(caster: Character, direction: Vector3) -> Array[Hurtbox]:
	var center := caster.global_position + direction * offset + Vector3.UP
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = Hurtbox.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var targets: Array[Hurtbox] = []
	for hit in caster.get_world_3d().direct_space_state.intersect_shape(query, 32):
		var hurtbox := hit.collider as Hurtbox
		if hurtbox and hurtbox != caster.hurtbox and _in_arc(caster, direction, hurtbox):
			targets.append(hurtbox)
	var origin := caster.global_position
	targets.sort_custom(func(a: Hurtbox, b: Hurtbox) -> bool:
		return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position))
	if max_targets > 0 and targets.size() > max_targets:
		targets.resize(max_targets)
	return targets


func _in_arc(caster: Character, direction: Vector3, hurtbox: Hurtbox) -> bool:
	if arc_degrees >= 360.0:
		return true
	var to_target := hurtbox.global_position - caster.global_position
	to_target.y = 0.0
	if to_target.is_zero_approx():
		return true
	return rad_to_deg(direction.angle_to(to_target)) <= arc_degrees * 0.5


func _hit(caster: Character, target: Hurtbox) -> void:
	if damage_kind == DamageKind.NONE:
		if force_flinch and target.owner and target.owner.has_method(&"force_flinch"):
			target.owner.force_flinch(caster)
		return
	var info: DamageInfo
	if damage_kind == DamageKind.MAGIC:
		info = caster.stats.roll_magic_damage(damage_scale())
	else:
		info = caster.stats.roll_damage(null, caster.get_weapon_bonus())
		info.amount *= damage_scale()
	info.posture_multiplier = posture_multiplier
	info.force_flinch = force_flinch
	target.receive_hit(info, caster)


## Destello provisorio que marca el área (esfera que se expande y desaparece).
func _spawn_flash(caster: Character, direction: Vector3) -> void:
	var size := radius if arc_degrees >= 360.0 else radius * 0.5
	var distance := offset if arc_degrees >= 360.0 else offset + radius * 0.5
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = flash_color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var flash := MeshInstance3D.new()
	flash.mesh = mesh
	caster.get_parent().add_child(flash)
	flash.global_position = caster.global_position + direction * distance + Vector3.UP
	flash.scale = Vector3.ONE * 0.3
	var tween := flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE, 0.15)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)
