## Datos de un escudo. Es un "arma" de una mano que solo va en la mano izquierda.
## No ataca; su ventaja es un bloqueo muy superior (ver 'block' en HandItemData).
## Un archivo .tres por escudo en data/weapons/.
class_name ShieldData
extends HandItemData


func can_go_in(slot: EquipmentSlot.Slot) -> bool:
	return slot == EquipmentSlot.Slot.OFF_HAND


func get_default_slot() -> EquipmentSlot.Slot:
	return EquipmentSlot.Slot.OFF_HAND
