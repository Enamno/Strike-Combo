## Arma en la mano (espada, mandoble o puño): datos de balanceo + hitbox.
##
## El movimiento del golpe lo hace el brazo del Mannequin; la Hitbox va pegada
## a la hoja (o al puño), así que barre exactamente por donde pasa el arma.
##
## Estructura esperada de la escena:
##   Weapon (Node3D)    -> origen = empuñadura (en la mano); la hoja sigue al antebrazo (-Y)
##   ├── (mallas)
##   └── Hitbox
class_name Weapon
extends Node3D

@export var data: WeaponData
## Espacio en que está equipada (lo asigna EquipmentComponent).
var slot := -1

@onready var hitbox: Hitbox = $Hitbox

var _wielder: Node3D


func _ready() -> void:
	_assign_hitbox()


## Asigna el personaje dueño. Puede llamarse antes de que el arma esté en el árbol.
func equip(wielder: Node3D) -> void:
	_wielder = wielder
	if is_node_ready():
		_assign_hitbox()


func _assign_hitbox() -> void:
	hitbox.source = _wielder
	hitbox.item_slot = slot
	hitbox.attacker = _wielder.get("stats") as StatsComponent if _wielder else null


func begin_attack(_attack: AttackData) -> void:
	hitbox.deactivate()


func set_hitbox_active(active: bool, attack: AttackData = null) -> void:
	if active:
		hitbox.activate(attack)
	else:
		hitbox.deactivate()


func end_attack() -> void:
	hitbox.deactivate()
