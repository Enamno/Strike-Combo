## Atajos de prueba para cambiar el equipo sin menú (solo para desarrollo).
##   F1: Espada + Escudo    F2: Dos espadas    F3: Mandoble (dos manos)
##   F4: Sin armas          F5: Quitar / poner toda la armadura
##   F6: Cambiar de conjunto (ligero → medio → pesado)
class_name EquipmentDebug
extends Node

const SWORD := preload("res://data/weapons/sword.tres")
const SHIELD := preload("res://data/weapons/wooden_shield.tres")
const GREATSWORD := preload("res://data/weapons/greatsword.tres")

const ARMOR_SLOTS := [
	EquipmentSlot.Slot.HELMET, EquipmentSlot.Slot.CHEST, EquipmentSlot.Slot.KNEES,
	EquipmentSlot.Slot.BOOTS, EquipmentSlot.Slot.CAPE,
]

## Conjuntos completos por peso, en el orden de ArmorData.Tier.
const ARMOR_SETS := [
	["linen_hood", "linen_tunic", "linen_kneepads", "soft_boots"],
	["leather_cap", "leather_chest", "leather_kneepads", "leather_boots"],
	["iron_helmet", "iron_cuirass", "iron_kneepads", "iron_boots"],
]

@export var player: Player

var _stored_armor: Array[EquipmentData] = []
var _next_set := 0


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo) or player == null:
		return
	var equipment := player.equipment
	match event.physical_keycode:
		KEY_F1:
			equipment.equip(SWORD, EquipmentSlot.Slot.MAIN_HAND)
			equipment.equip(SHIELD, EquipmentSlot.Slot.OFF_HAND)
		KEY_F2:
			equipment.equip(SWORD, EquipmentSlot.Slot.MAIN_HAND)
			equipment.equip(SWORD, EquipmentSlot.Slot.OFF_HAND)
		KEY_F3:
			equipment.equip(GREATSWORD, EquipmentSlot.Slot.MAIN_HAND)
		KEY_F4:
			equipment.unequip(EquipmentSlot.Slot.MAIN_HAND)
			equipment.unequip(EquipmentSlot.Slot.OFF_HAND)
		KEY_F5:
			_toggle_armor(equipment)
		KEY_F6:
			equip_set(_next_set)
			_next_set = (_next_set + 1) % ARMOR_SETS.size()


func _toggle_armor(equipment: EquipmentComponent) -> void:
	if _stored_armor.is_empty():
		for slot in ARMOR_SLOTS:
			var piece := equipment.get_item(slot)
			if piece:
				_stored_armor.append(piece)
				equipment.unequip(slot)
	else:
		for piece in _stored_armor:
			equipment.equip(piece)
		_stored_armor.clear()


func equip_set(tier: int) -> void:
	_stored_armor.clear()
	for piece: String in ARMOR_SETS[tier]:
		player.equipment.equip(load("res://data/armor/%s.tres" % piece))
