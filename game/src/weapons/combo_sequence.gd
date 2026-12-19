## Arma la secuencia de golpes del clic izquierdo según lo que hay en cada mano.
## Lógica pura (sin nodos) para poder testearla.
##
## - Un arma (en cualquier mano, o de dos manos): su propio combo.
## - Dos armas: el combo mantiene su largo; cada golpe lo da una mano, alternando
##   D, I, D..., con el golpe de esa posición en el combo de esa mano:
##   D1, I2, D3 (el remate con la derecha). Termina en el primer golpe final.
class_name ComboSequence
extends RefCounted


## Cada paso es { "hand": EquipmentSlot.Slot, "attack": AttackData }.
## loadout: combos armados por el jugador (sin él, o sin combo propio, se usa el básico).
static func build(main_hand: WeaponData, off_hand: WeaponData, loadout: ComboLoadout = null) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var main_combo := _combo_of(main_hand, loadout)
	var off_combo := _combo_of(off_hand, loadout)

	if off_combo.is_empty():
		return _single(main_combo, EquipmentSlot.Slot.MAIN_HAND)
	if main_combo.is_empty():
		return _single(off_combo, EquipmentSlot.Slot.OFF_HAND)

	for i in maxi(main_combo.size(), off_combo.size()):
		var use_off := i % 2 == 1
		var combo: Array = off_combo if use_off else main_combo
		if i >= combo.size():
			break
		var attack: AttackData = combo[i]
		steps.append({"hand": EquipmentSlot.Slot.OFF_HAND if use_off else EquipmentSlot.Slot.MAIN_HAND,
				"attack": attack})
		if attack.is_finisher():
			break   # golpe final: la cadena termina aquí
	return steps


## Puños (sin armas): los golpes alternan derecha/izquierda (D, I, D...).
## Si la izquierda está ocupada (escudo), todos los golpes son con la derecha.
static func build_unarmed(fists: WeaponData, off_hand_free: bool, loadout: ComboLoadout = null) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	if fists == null:
		return steps
	var combo := _combo_of(fists, loadout)
	for i in combo.size():
		var use_left := off_hand_free and i % 2 == 1
		steps.append({
			"hand": EquipmentSlot.Slot.OFF_HAND if use_left else EquipmentSlot.Slot.MAIN_HAND,
			"attack": combo[i],
		})
	return steps


static func _single(combo: Array, hand: EquipmentSlot.Slot) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for attack in combo:
		steps.append({"hand": hand, "attack": attack})
	return steps


static func _combo_of(weapon: WeaponData, loadout: ComboLoadout) -> Array:
	if weapon == null:
		return []
	return loadout.get_combo(weapon) if loadout else weapon.combo
