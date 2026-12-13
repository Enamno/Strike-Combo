## Teletransporte instantáneo hacia donde apunta (Parpadeo). Atraviesa enemigos, no paredes:
## si hay una en el camino, aparece justo antes.
## Distancia = movilidad: mobility_percent de (velocidad de movimiento × 0,1 m) → 200% = 8 m.
@tool
class_name BlinkAbility
extends AbilityData

const WORLD_LAYER := 1
const WALL_MARGIN := 0.6

@export var flash_color := Color(0.6, 0.5, 1.0, 0.5)


func get_distance(attributes: Attributes) -> float:
	return attributes.move_speed() * 0.1 * mobility_percent / 100.0


func get_scaled_values(stats: StatsComponent, _weapon_bonus: float) -> Dictionary:
	return {"distancia": [get_distance(stats.attributes), mobility_percent, "velocidad de movimiento × 0,1 m"]}


func activate(caster: Character) -> void:
	var direction := caster.get_attack_direction()
	direction.y = 0.0
	direction = direction.normalized()
	var distance := get_distance(caster.stats.attributes)
	var chest := caster.global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(chest, chest + direction * (distance + WALL_MARGIN), WORLD_LAYER)
	var wall := caster.get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		distance = maxf(0.0, chest.distance_to(wall.position) - WALL_MARGIN)
	_spawn_flash(caster)
	caster.global_position += direction * distance
	caster.velocity = Vector3.ZERO
	_spawn_flash(caster)


func _spawn_flash(caster: Character) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.6
	mesh.height = 1.8
	var material := StandardMaterial3D.new()
	material.albedo_color = flash_color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var flash := MeshInstance3D.new()
	flash.mesh = mesh
	caster.get_parent().add_child(flash)
	flash.global_position = caster.global_position + Vector3.UP
	var tween := flash.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)
