## Pieza de armadura: casco, pechera, rodilleras, botas o capa.
## Un archivo .tres por pieza en data/armor/.
class_name ArmorData
extends EquipmentData

@export var slot: EquipmentSlot.Slot = EquipmentSlot.Slot.HELMET   ## Espacio fijo de la pieza
@export var defense := 0.0       ## Reduce el daño recibido (ver EquipmentStats)
@export var poise_bonus := 0.0   ## Suma postura máxima: aguanta más golpes antes de aturdirse
