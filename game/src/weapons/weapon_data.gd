## Datos de un arma (una o dos manos). Un archivo .tres por arma en data/weapons/.
class_name WeaponData
extends HandItemData

## Cadena de combo limitada: el último golpe no se puede encadenar.
@export var combo: Array[AttackData] = []
## Daño extra que suma el arma al daño físico del personaje (y al costo de stamina del golpe).
@export var damage_bonus := 0.0
