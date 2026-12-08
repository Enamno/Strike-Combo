## Arma la secuencia de golpes del clic izquierdo según lo que hay en cada mano.
## Lógica pura (sin nodos) para poder testearla.
##
## - Un arma (en cualquier mano, o de dos manos): su propio combo.
## - Dos armas: alterna manos  D1, I1, D2, I2, ...  y termina en el primer golpe
##   final (combo_window = 0). Con dos espadas: D1, I1, D2, I2, D3.
class_name ComboSequence
extends RefCounted


## Cada paso es { "hand": EquipmentSlot.Slot, "attack": AttackData }.
static func build(main_hand: WeaponData, off_hand: WeaponData) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var main_combo: Array = main_hand.combo if main_hand else []
	var off_combo: Array = off_hand.combo if off_hand else []

	if off_combo.is_empty():
		return _single(main_combo, EquipmentSlot.Slot.MAIN_HAND)
	if main_combo.is_empty():
		return _single(off_combo, EquipmentSlot.Slot.OFF_HAND)

	for i in maxi(main_combo.size(), off_combo.size()):
		for pair in [[main_combo, EquipmentSlot.Slot.MAIN_HAND], [off_combo, EquipmentSlot.Slot.OFF_HAND]]:
			var combo: Array = pair[0]
			if i >= combo.size():
				continue
			var attack: AttackData = combo[i]
			steps.append({"hand": pair[1], "attack": attack})
			if attack.combo_window <= 0.0:
				return steps   # golpe final: la cadena termina aquí
	return steps


## Puños (sin armas): los golpes alternan derecha/izquierda (D, I, D...).
## Si la izquierda está ocupada (escudo), todos los golpes son con la derecha.
static func build_unarmed(fists: WeaponData, off_hand_free: bool) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	if fists == null:
		return steps
	for i in fists.combo.size():
		var use_left := off_hand_free and i % 2 == 1
		steps.append({
			"hand": EquipmentSlot.Slot.OFF_HAND if use_left else EquipmentSlot.Slot.MAIN_HAND,
			"attack": fists.combo[i],
		})
	return steps


static func _single(combo: Array, hand: EquipmentSlot.Slot) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for attack in combo:
		steps.append({"hand": hand, "attack": attack})
	return steps
