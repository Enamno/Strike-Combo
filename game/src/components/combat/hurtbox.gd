## Zona que RECIBE golpes. Aplica el daño (tras armadura) a la vida y la postura.
##
## Bloqueo: mientras 'block' no sea null, los golpes que llegan de frente
## (dentro de block.angle_degrees) pierden menos VIDA (block.damage_reduction). La stamina
## (1 por punto) y la postura pagan el daño completo tras la armadura.
## Si la stamina se agota al bloquear, la guardia se rompe.
class_name Hurtbox
extends Area3D

signal hit_received(info: DamageInfo, source: Node3D, damage: float, blocked: bool)   ## damage = final, tras armadura y bloqueo
signal guard_broken

const LAYER := 1 << 3   ## Capa 4: "hurtboxes" (ver project.godot)

@export var stats: StatsComponent
## Nodo cuyo frente (-Z) define hacia dónde se bloquea. Si es null, usa el owner.
@export var facing_node: Node3D

## Mientras sea true ignora los golpes (frames de invencibilidad de la esquiva).
var invulnerable := false
## Bloqueo activo (null = no está bloqueando). Lo asigna el estado Block del personaje.
var block: BlockStats


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false
	monitorable = true


## Devuelve true si el golpe se aplicó (bloqueado o no).
func receive_hit(info: DamageInfo, source: Node3D) -> bool:
	if invulnerable:
		return false

	# Pasiva del atacante (Impulso, Ejecutor...): ajusta el golpe antes de las defensas
	var passive := PassiveAbility.of(source)
	if passive:
		passive.modify_outgoing(info, source, owner)
	info.apply_critical()   # el crítico va al final del orden del daño

	var damage := stats.mitigate(info) if stats else info.amount
	var blocked := block != null and not info.ignores_block and is_in_front(source)

	# El bloqueo solo protege la vida. Stamina y postura pagan el daño completo tras la armadura.
	var health_ratio := 1.0
	if blocked:
		health_ratio = 1.0 - block.damage_reduction
		if stats:
			stats.stamina.reduce(damage)   # 1 de stamina por punto de daño tras la armadura

	# La postura se desgasta más o menos según lo que hace (atacando, bloqueando, quieto)
	var posture_multiplier: float = owner.get_posture_loss_multiplier() \
			if owner and owner.has_method(&"get_posture_loss_multiplier") else 1.0
	posture_multiplier *= info.posture_multiplier
	var final_damage := stats.apply_damage(damage, posture_multiplier, health_ratio) \
			if stats else damage * health_ratio
	if passive:
		passive.on_damage_dealt(info, source, owner, final_damage)   # p. ej. Sed de sangre
	hit_received.emit(info, source, final_damage, blocked)

	if blocked and stats and stats.stamina.is_depleted():
		guard_broken.emit()
	return true


## ¿El atacante está dentro del arco que cubre el bloqueo?
func is_in_front(source: Node3D) -> bool:
	if source == null or block == null:
		return false
	return is_within_front_arc(source, block.angle_degrees)


## ¿El atacante está dentro del arco frontal de arc_degrees (centrado donde mira)?
func is_within_front_arc(source: Node3D, arc_degrees: float) -> bool:
	if source == null:
		return true
	var facing := facing_node if facing_node else owner as Node3D
	var forward := -facing.global_basis.z
	var to_source := source.global_position - facing.global_position
	forward.y = 0.0
	to_source.y = 0.0
	if to_source.is_zero_approx():
		return true
	var angle := rad_to_deg(forward.angle_to(to_source))
	return angle <= arc_degrees * 0.5
