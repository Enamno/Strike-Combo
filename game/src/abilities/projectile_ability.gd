## Lanza un proyectil hacia donde apunta (sin fijar objetivo): Cuchillo arrojadizo.
## Daño = offense_percent del ataque base físico. Velocidad de referencia ~25 m/s.
@tool
class_name ProjectileAbility
extends AbilityData

@export_group("Proyectil")
@export var speed := 25.0
@export var max_range := 12.0
@export var projectile_radius := 0.3
@export var color := Color(0.85, 0.9, 1.0)


func damage_scale() -> float:
	return offense_percent / 100.0


func get_scaled_values(stats: StatsComponent, weapon_bonus: float) -> Dictionary:
	return {"daño": [stats.get_attack_power(weapon_bonus) * damage_scale(), offense_percent, "daño físico"]}


func activate(caster: Character) -> void:
	var direction := caster.get_attack_direction()
	direction.y = 0.0
	var projectile := Projectile.new()
	projectile.ability = self
	projectile.caster = caster
	projectile.direction = direction.normalized()
	projectile.add_child(_make_mesh())
	caster.get_parent().add_child(projectile)
	projectile.global_position = caster.global_position + Vector3.UP * 1.2 + projectile.direction * 0.5
	projectile.look_at(projectile.global_position + projectile.direction)


func hit(caster: Character, target: Hurtbox) -> void:
	var info := caster.stats.roll_damage(null, caster.get_weapon_bonus())
	info.amount *= damage_scale()
	target.receive_hit(info, caster)


## Forma provisoria: un cuchillo alargado.
func _make_mesh() -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.06, 0.06, 0.45)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance
