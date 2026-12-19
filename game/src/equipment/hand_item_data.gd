## Base de todo lo que se lleva en las manos (categoría "armas"): armas y escudos.
class_name HandItemData
extends EquipmentData

enum Handedness { ONE_HANDED, TWO_HANDED }
## Tipo de objeto. Algunas habilidades exigen ciertas categorías (ver AbilityData).
## (Los nuevos van al final para no cambiar los números guardados en los .tres.)
enum Category { UNARMED, SWORD, GREATSWORD, DAGGER, AXE, SHIELD, STAFF, ORB, GLOVES,
		MACE, SPEAR, RAPIER, HAMMER, HAND_AXE, PISTOL, BOW, RIFLE }
## Clase de peso: define qué golpes sueltos puede usar en su combo (los enseñan maestros/NPC).
## Las de alcance no tienen combo: solo disparan.
enum WeightClass { LIGHT, MEDIUM, HEAVY, RANGED }

## Orbe y bastón son de alcance; habilidades (orbe → estilo guantes) y pasivas
## (bastón → estilo espadón) podrán volverlos cuerpo a cuerpo más adelante.
const WEIGHT_CLASSES := {
	Category.GREATSWORD: WeightClass.HEAVY, Category.MACE: WeightClass.HEAVY,
	Category.AXE: WeightClass.HEAVY,
	Category.SWORD: WeightClass.MEDIUM, Category.HAND_AXE: WeightClass.MEDIUM,
	Category.SPEAR: WeightClass.MEDIUM, Category.RAPIER: WeightClass.MEDIUM,
	Category.HAMMER: WeightClass.MEDIUM, Category.SHIELD: WeightClass.MEDIUM,
	Category.DAGGER: WeightClass.LIGHT, Category.GLOVES: WeightClass.LIGHT,
	Category.UNARMED: WeightClass.LIGHT,
	Category.PISTOL: WeightClass.RANGED, Category.BOW: WeightClass.RANGED,
	Category.RIFLE: WeightClass.RANGED, Category.ORB: WeightClass.RANGED,
	Category.STAFF: WeightClass.RANGED,
}

@export var category: Category = Category.SWORD

## Una mano: va en cualquier mano (se pueden llevar dos).
## Dos manos: ocupa ambas manos; solo se equipa en la mano derecha.
@export var handedness: Handedness = Handedness.ONE_HANDED

## Cómo bloquea este objeto (clic derecho). Se usa el mejor bloqueo entre ambas manos.
@export var block: BlockStats


func weight_class() -> WeightClass:
	return WEIGHT_CLASSES.get(category, WeightClass.MEDIUM)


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
