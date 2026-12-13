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
@export_range(0.0, 1.0) var armor_ignore := 0.0   ## Fracción de la armadura que ignora
## Debilitación que aplica a cada objetivo alcanzado (escala con el Rencor de quien la lanza).
@export var target_effect: StatusEffect

@export_group("Varios golpes")
## offense_percent se reparte entre los golpes (Ráfaga: 200% en 5 golpes = 40% cada uno).
@export var hit_count := 1
@export var hit_interval := 0.12
## Parte del daño que sale de la velocidad de ataque en vez del daño físico
## (0,5 = mitad y mitad: 20% daño + 20% vel. ataque por golpe).
@export_range(0.0, 1.0) var attack_speed_share := 0.0

@export_group("Área")
@export var offset := 0.0               ## Metros hacia adelante del centro (0 = alrededor del personaje)
@export var radius := 2.0
@export_range(1.0, 360.0) var arc_degrees := 360.0   ## Arco al frente; 360 = en todas direcciones
@export var max_targets := 0            ## 0 = todos los que alcance; 1 = solo el más cercano
@export var flash_color := Color(1.0, 0.75, 0.3, 0.5)


## Fracción del daño del personaje que hace CADA golpe (120% en 1 golpe = 1,2).
func damage_scale() -> float:
	return offense_percent / 100.0 / maxi(1, hit_count)


## Daño físico de un golpe (antes del crítico y de los efectos).
func physical_hit_power(stats: StatsComponent, weapon_bonus: float) -> float:
	var base := stats.get_attack_power(weapon_bonus) * (1.0 - attack_speed_share) \
			+ stats.attributes.attack_speed() * attack_speed_share
	return base * damage_scale()


func get_scaled_values(stats: StatsComponent, weapon_bonus: float) -> Dictionary:
	var percent := offense_percent / maxi(1, hit_count)
	var values := {}
	match damage_kind:
		DamageKind.PHYSICAL:
			var source := "daño físico" if attack_speed_share == 0.0 else "daño físico y velocidad de ataque"
			values["daño"] = [physical_hit_power(stats, weapon_bonus), percent, source]
		DamageKind.MAGIC:
			values["daño"] = [stats.attributes.magic_damage() * damage_scale(), percent, "daño mágico"]
	if target_effect:
		var power := stats.attributes.spite() / 10.0
		values["ralentiza"] = [absf(target_effect.move_speed_percent) * power,
			absf(target_effect.move_speed_percent) * 10.0, "Rencor"]
	return values


func activate(caster: Character) -> void:
	var direction := caster.get_attack_direction()
	direction.y = 0.0
	direction = direction.normalized()
	for i in maxi(1, hit_count):
		if i > 0:
			await caster.get_tree().create_timer(hit_interval, false, true).timeout
			if not is_instance_valid(caster) or caster.is_dead() or caster.is_in_state(&"Flinch"):
				return   # un retroceso corta la ráfaga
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
		var bonus := caster.get_weapon_bonus()
		info = caster.stats.roll_damage(null, bonus)   # con crítico y efectos (Furia)
		info.amount *= physical_hit_power(caster.stats, bonus) / maxf(0.001, caster.stats.get_attack_power(bonus))
	info.posture_multiplier = posture_multiplier
	info.force_flinch = force_flinch
	info.armor_ignore = armor_ignore
	if target.receive_hit(info, caster) and target_effect and target.stats:
		target.stats.effects.apply(target_effect, caster.stats.attributes.spite(), caster)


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
