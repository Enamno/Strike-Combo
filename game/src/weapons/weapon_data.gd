## Datos de un arma (una o dos manos). Un archivo .tres por arma en data/weapons/.
class_name WeaponData
extends HandItemData

## Cadena de combo limitada: el último golpe no se puede encadenar.
@export var combo: Array[AttackData] = []
