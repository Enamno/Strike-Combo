## Zona que HACE daño. Solo está activa durante la fase activa de un ataque
## y golpea a cada Hurtbox una sola vez por activación.
class_name Hitbox
extends Area3D

signal hit_landed(hurtbox: Hurtbox, info: DamageInfo)

## Personaje que ataca; sus propias hurtboxes se ignoran.
var source: Node3D
## Estadísticas del atacante: de ahí sale el daño (atributos).
var attacker: StatsComponent
## Bono de daño del arma.
var damage_bonus := 0.0

var _attack: AttackData
var _already_hit: Array[Hurtbox] = []


func _init() -> void:
	collision_layer = 0
	collision_mask = Hurtbox.LAYER
	monitorable = false
	monitoring = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func activate(attack: AttackData) -> void:
	_attack = attack
	_already_hit.clear()
	set_deferred("monitoring", true)


func deactivate() -> void:
	_attack = null
	set_deferred("monitoring", false)


func _on_area_entered(area: Area3D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or _attack == null:
		return
	if hurtbox.owner == source or hurtbox in _already_hit:
		return

	_already_hit.append(hurtbox)
	var info := attacker.roll_damage(_attack, damage_bonus) if attacker \
		else DamageInfo.create(_attack, Attributes.new().physical_damage() + damage_bonus)
	if hurtbox.receive_hit(info, source):
		hit_landed.emit(hurtbox, info)
