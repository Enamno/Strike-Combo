## Datos de un escudo. Es un "arma" de una mano que solo va en la mano izquierda.
## Su ventaja es un bloqueo muy superior (ver 'block' en HandItemData).
## No tiene combo propio: solo da el REMATE (finisher) del combo de la mano derecha
## (o de los puños si la derecha está libre). Ver ComboSequence.
## Un archivo .tres por escudo en data/weapons/.
class_name ShieldData
extends HandItemData

## Golpe con el que remata el combo (p. ej. Empujón de escudo).
@export var finisher: AttackData


func can_go_in(slot: EquipmentSlot.Slot) -> bool:
	return slot == EquipmentSlot.Slot.OFF_HAND


func get_default_slot() -> EquipmentSlot.Slot:
	return EquipmentSlot.Slot.OFF_HAND
