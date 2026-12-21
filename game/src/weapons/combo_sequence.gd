## Arma la secuencia de golpes del clic izquierdo según lo que hay en cada mano.
## Lógica pura (sin nodos) para poder testearla.
##
## - Un arma (en cualquier mano, o de dos manos): su propio combo.
## - Dos manos ocupadas (arma + arma, o arma + escudo): la derecha da los golpes de su
##   combo y la izquierda da el REMATE (el remate de su combo, o el del escudo):
##   espada + escudo = Tajo D, Revés D, Empujón I.
## - Sin armas: puños alternando D, I, D. Con escudo: puños con la derecha y el escudo remata.
class_name ComboSequence
extends RefCounted

const MAIN := EquipmentSlot.Slot.MAIN_HAND
const OFF := EquipmentSlot.Slot.OFF_HAND


## Cada paso es { "hand": EquipmentSlot.Slot, "attack": AttackData }.
## off_hand: arma o escudo de la izquierda (o null).
## loadout: combos armados por el jugador (sin él, o sin combo propio, se usa el básico).
static func build(main_hand: WeaponData, off_hand: HandItemData, loadout: ComboLoadout = null) -> Array[Dictionary]:
	var main_combo := _combo_of(main_hand, loadout)
	if main_combo.is_empty():
		return _single(_combo_of(off_hand as WeaponData, loadout), OFF)
	return _two_hands(main_hand, main_combo, off_hand, loadout)


## Puños (sin armas). off_hand: lo que hay en la izquierda (null = libre, o un escudo).
static func build_unarmed(fists: WeaponData, off_hand: HandItemData, loadout: ComboLoadout = null) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	if fists == null:
		return steps
	var combo := _combo_of(fists, loadout)
	if off_hand != null:
		return _two_hands(fists, combo, off_hand, loadout)
	for i in combo.size():
		steps.append({"hand": OFF if i % 2 == 1 else MAIN, "attack": combo[i]})
	return steps


## Combo propio (armado en el editor): se respeta tal cual; el remate lo da la izquierda
## si es un arma, o si es el golpe del escudo. Si usa un golpe que ya no está disponible
## (p. ej. el Empujón tras quitarse el escudo), se usa el predeterminado.
## Sin combo propio: golpes de la derecha + remate de la izquierda.
static func _two_hands(main: WeaponData, combo: Array, off_hand: HandItemData, loadout: ComboLoadout) -> Array[Dictionary]:
	var custom: bool = loadout != null and loadout.has_custom(main) \
			and combo.all(func(hit: AttackData) -> bool: return hit in loadout.available_hits(main, off_hand))
	if not custom:
		var basic := main.combo if loadout and loadout.has_custom(main) else combo
		return _with_off_finisher(basic, _finisher_of(off_hand, loadout))
	var steps := _single(combo, MAIN)
	var finisher: AttackData = combo[-1]
	var shield_hit: bool = off_hand is ShieldData and finisher == off_hand.finisher
	if off_hand is WeaponData or shield_hit:
		steps[-1].hand = OFF
	return steps


## Golpes del combo con la derecha; si la izquierda tiene remate, lo reemplaza.
static func _with_off_finisher(combo: Array, off_finisher: AttackData) -> Array[Dictionary]:
	if off_finisher == null:
		return _single(combo, MAIN)
	var steps: Array[Dictionary] = []
	for attack: AttackData in combo:
		if attack.is_finisher():
			break
		steps.append({"hand": MAIN, "attack": attack})
	steps.append({"hand": OFF, "attack": off_finisher})
	return steps


## Remate que da la izquierda: el del escudo, o el último golpe del combo del arma.
static func _finisher_of(item: HandItemData, loadout: ComboLoadout) -> AttackData:
	if item is ShieldData:
		return item.finisher
	var combo := _combo_of(item as WeaponData, loadout)
	if combo.is_empty() or not (combo[-1] as AttackData).is_finisher():
		return null
	return combo[-1]


static func _single(combo: Array, hand: EquipmentSlot.Slot) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for attack in combo:
		steps.append({"hand": hand, "attack": attack})
	return steps


static func _combo_of(weapon: WeaponData, loadout: ComboLoadout) -> Array:
	if weapon == null:
		return []
	return loadout.get_combo(weapon) if loadout else weapon.combo
