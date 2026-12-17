## Equipamiento de un personaje. Todos los espacios son opcionales (pueden quedar vacíos).
##
## Reglas de las manos (categoría "armas"):
## - Arma de una mano: en cualquier mano (se pueden llevar dos).
## - Arma de dos manos: solo en la mano derecha y deja la izquierda vacía.
##   Equipar algo en la izquierda quita el arma de dos manos.
## - Escudo: solo en la mano izquierda.
## - Sin ningún arma: se usan los puños (las manos libres reciben una hitbox de puño).
##
## También coloca el visual de cada pieza en sus sockets (dentro del cuerpo)
## y aplica defensa, postura, peso y los puntos por estadística de cada pieza a las stats.
class_name EquipmentComponent
extends Node

signal equipment_changed(slot: EquipmentSlot.Slot, item: EquipmentData)

const MAIN_HAND := EquipmentSlot.Slot.MAIN_HAND
const OFF_HAND := EquipmentSlot.Slot.OFF_HAND

@export var stats: StatsComponent
@export var sockets_root: Node3D   ## Nodo bajo el cual se buscan los sockets (a cualquier profundidad)
@export var wielder: Node3D        ## Personaje dueño (las armas ignoran sus propias hurtbox)

@export_group("Peso")
@export var carry_capacity := 60.0
@export_range(0.0, 1.0) var speed_penalty := 0.2           ## Velocidad perdida con carga completa
@export_range(0.0, 1.0) var stamina_regen_penalty := 0.4   ## Regeneración perdida con carga completa
@export var dodge_cost_penalty := 0.6                      ## Costo extra de esquiva con carga completa

@export_group("Sin armas")
@export var unarmed_weapon: WeaponData   ## Puños: se usan si no hay ningún arma en las manos
@export var unarmed_block: BlockStats    ## Bloqueo con los brazos

@export_group("Equipo inicial")
@export var starting_main_hand: HandItemData
@export var starting_off_hand: HandItemData
@export var starting_armor: Array[ArmorData] = []

var summary := EquipmentStats.new()

var _items := {}     # EquipmentSlot.Slot -> EquipmentData
var _instances := {} # EquipmentSlot.Slot -> ItemInstance (pieza concreta, con su progreso)
var _visuals := {}   # EquipmentSlot.Slot -> Array[Node3D] (rodilleras y botas: uno por pierna)
var _fists := {}     # EquipmentSlot.Slot -> Weapon (hitbox de puño en manos libres)


func _ready() -> void:
	if starting_main_hand:
		equip(starting_main_hand, MAIN_HAND)
	if starting_off_hand:
		equip(starting_off_hand, OFF_HAND)
	for armor in starting_armor:
		if armor:
			equip(armor)
	_recalculate()
	_refresh_fists()


## Equipa una pieza base (crea una pieza concreta nueva, nivel 1).
## Para objetos de mano se puede indicar la mano (si no, usa su mano por defecto).
## Devuelve false si la pieza no puede ir en ese espacio.
func equip(item: EquipmentData, slot: int = -1) -> bool:
	return equip_instance(ItemInstance.new(item), slot)


## Equipa una pieza concreta (con su nivel y puntos repartidos).
func equip_instance(instance: ItemInstance, slot: int = -1) -> bool:
	var item := instance.data
	var target := _resolve_slot(item, slot)
	if not can_equip(item, target):
		push_warning("No se puede equipar '%s' en %s." % [item.display_name, EquipmentSlot.DISPLAY_NAMES.get(target, "?")])
		return false

	_apply_hand_rules(item, target)
	unequip(target, false)
	_items[target] = item
	_instances[target] = instance
	_spawn_visuals(item, target)
	_recalculate()
	_refresh_fists()
	equipment_changed.emit(target, item)
	return true


func unequip(slot: EquipmentSlot.Slot, notify := true) -> void:
	for visual in _visuals.get(slot, []):
		visual.queue_free()
	_visuals.erase(slot)
	_instances.erase(slot)
	if _items.erase(slot) and notify:
		_recalculate()
		_refresh_fists()
		equipment_changed.emit(slot, null)


func can_equip(item: EquipmentData, slot: int) -> bool:
	if item is ArmorData:
		return slot == item.slot
	if item is HandItemData:
		return item.can_go_in(slot)
	return false


func get_item(slot: EquipmentSlot.Slot) -> EquipmentData:
	return _items.get(slot)


## Pieza concreta (con su progreso) en un espacio; null si está vacío.
func get_instance(slot: EquipmentSlot.Slot) -> ItemInstance:
	return _instances.get(slot)


## Vuelve a aplicar los stats del equipo (p. ej. tras repartir puntos en una pieza puesta).
func refresh_stats() -> void:
	_recalculate()


func is_empty(slot: EquipmentSlot.Slot) -> bool:
	return not _items.has(slot)


## ¿Hay algún arma (no escudo) en las manos?
func has_any_weapon() -> bool:
	return get_item(MAIN_HAND) is WeaponData or get_item(OFF_HAND) is WeaponData


## Arma (o puño) en la mano indicada; null si está vacía o tiene un escudo.
func get_weapon(slot: EquipmentSlot.Slot = MAIN_HAND) -> Weapon:
	var visuals: Array = _visuals.get(slot, [])
	if not visuals.is_empty() and visuals[0] is Weapon:
		return visuals[0]
	return _fists.get(slot)


func get_shield() -> ShieldData:
	return get_item(OFF_HAND) as ShieldData


func has_two_handed_weapon() -> bool:
	var main := get_item(MAIN_HAND) as HandItemData
	return main != null and main.is_two_handed()


## El mejor bloqueo entre ambas manos (más absorción); sin nada útil, el bloqueo sin armas.
func get_block_stats() -> BlockStats:
	var slot := get_block_slot()
	return (get_item(slot) as HandItemData).block if slot != -1 else unarmed_block


## Mano cuya pieza bloquea (la de mejor bloqueo); -1 si se bloquea sin armas
## (también si está desarmado: Desarme).
func get_block_slot() -> int:
	var best_slot := -1
	var character := owner as Character
	if character and character.stats and character.stats.effects.is_disarmed():
		return best_slot
	var best := unarmed_block
	for slot in [MAIN_HAND, OFF_HAND]:
		var item := get_item(slot) as HandItemData
		if item and item.block and (best == null or item.block.damage_reduction > best.damage_reduction):
			best = item.block
			best_slot = slot
	return best_slot


# --- Experiencia de las piezas -----------------------------------------------

## Da experiencia a la pieza de un espacio. ContributionTracker.ARMOR la reparte en partes
## iguales entre las armaduras puestas. Un espacio vacío (puños) no la aprovecha.
func add_experience(slot: int, amount: float) -> void:
	if slot == ContributionTracker.ARMOR:
		var armors := _instances.values().filter(func(i: ItemInstance) -> bool: return i.data is ArmorData)
		for armor in armors:
			armor.add_experience(amount / armors.size())
		return
	var instance := get_instance(MAIN_HAND if slot == -1 else slot)
	if instance:
		instance.add_experience(amount)


# --- Efectos del peso --------------------------------------------------------

func get_speed_multiplier() -> float:
	return maxf(0.3, 1.0 - speed_penalty * summary.load_ratio)


func get_stamina_regen_multiplier() -> float:
	return maxf(0.1, 1.0 - stamina_regen_penalty * summary.load_ratio)


func get_dodge_cost_multiplier() -> float:
	return 1.0 + dodge_cost_penalty * summary.load_ratio


# --- Interno -----------------------------------------------------------------

func _resolve_slot(item: EquipmentData, slot: int) -> int:
	if item is ArmorData:
		return item.slot
	if slot == -1 and item is HandItemData:
		return item.get_default_slot()
	return slot


func _apply_hand_rules(item: EquipmentData, slot: int) -> void:
	if not item is HandItemData:
		return
	if item.is_two_handed():
		unequip(OFF_HAND)          # dos manos: libera la izquierda
	elif slot == OFF_HAND and has_two_handed_weapon():
		unequip(MAIN_HAND)         # algo en la izquierda: quita el arma de dos manos


func _spawn_visuals(item: EquipmentData, slot: int) -> void:
	if item.scene == null:
		return
	var spawned: Array[Node3D] = []
	for socket_name in EquipmentSlot.SOCKET_NAMES[slot]:
		var visual := _spawn_in_socket(item.scene, socket_name, slot, item as WeaponData)
		if visual:
			spawned.append(visual)
	_visuals[slot] = spawned


## Instancia una escena en un socket. Si es un arma, le asigna sus datos y su dueño.
func _spawn_in_socket(scene: PackedScene, socket_name: StringName, slot: int, weapon_data: WeaponData = null) -> Node3D:
	if sockets_root == null:
		return null
	var socket := sockets_root.find_child(socket_name, true, false) as Node3D
	if socket == null:
		push_warning("EquipmentComponent: falta el socket '%s'." % socket_name)
		return null

	var visual := scene.instantiate() as Node3D
	if visual is Weapon:
		visual.data = weapon_data
		visual.slot = slot
		visual.equip(wielder)
	socket.add_child(visual)
	return visual


## Puños: sin ningún arma, cada mano libre recibe una hitbox de puño.
func _refresh_fists() -> void:
	for slot in [MAIN_HAND, OFF_HAND]:
		var wants_fist := unarmed_weapon != null and not has_any_weapon() and is_empty(slot)
		var has_fist := _fists.has(slot)
		if wants_fist and not has_fist:
			var fist := _spawn_in_socket(unarmed_weapon.scene, EquipmentSlot.SOCKET_NAMES[slot][0], slot, unarmed_weapon)
			if fist:
				_fists[slot] = fist
		elif not wants_fist and has_fist:
			_fists[slot].queue_free()
			_fists.erase(slot)


func _recalculate() -> void:
	summary = EquipmentStats.calculate(_instances.values(), carry_capacity)
	if stats == null or stats.health == null:
		return
	stats.bonus_armor = summary.total_defense
	stats.set_equipment_points(summary.stat_points)
	stats.poise.set_max_bonus(summary.total_poise_bonus)
	stats.stamina.set_regen_modifier(&"equipment", get_stamina_regen_multiplier())
