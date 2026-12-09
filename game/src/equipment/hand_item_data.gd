## Base de todo lo que se lleva en las manos (categoría "armas"): armas y escudos.
class_name HandItemData
extends EquipmentData

enum Handedness { ONE_HANDED, TWO_HANDED }
## Tipo de objeto. Algunas habilidades exigen ciertas categorías (ver AbilityData).
enum Category { UNARMED, SWORD, GREATSWORD, DAGGER, AXE, SHIELD, STAFF, ORB, GLOVES }

@export var category: Category = Category.SWORD

## Una mano: va en cualquier mano (se pueden llevar dos).
## Dos manos: ocupa ambas manos; solo se equipa en la mano derecha.
@export var handedness: Handedness = Handedness.ONE_HANDED

## Cómo bloquea este objeto (clic derecho). Se usa el mejor bloqueo entre ambas manos.
@export var block: BlockStats


func is_two_handed() -> bool:
	return handedness == Handedness.TWO_HANDED


## Manos en las que se puede equipar. Las subclases lo restringen (p. ej. escudos).
func can_go_in(slot: EquipmentSlot.Slot) -> bool:
	if slot == EquipmentSlot.Slot.MAIN_HAND:
		return true
	return slot == EquipmentSlot.Slot.OFF_HAND and not is_two_handed()


## Mano por defecto al equipar sin indicar mano.
func get_default_slot() -> EquipmentSlot.Slot:
	return EquipmentSlot.Slot.MAIN_HAND
