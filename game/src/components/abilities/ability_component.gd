## Habilidades equipadas de un personaje: 4 activas (teclas 1-4) y 1 pasiva.
## Lo usan igual el jugador y los enemigos. Lleva los enfriamientos y paga los costos;
## lanzar la habilidad (emisión, efecto) lo hace el estado de lanzamiento.
class_name AbilityComponent
extends Node

const SLOT_COUNT := 4

signal ability_equipped(slot: int, ability: AbilityData)   ## slot -1 = pasiva
signal cooldown_started(slot: int, duration: float)
signal ability_cast(slot: int, ability: AbilityData)         ## Salió (terminó la emisión)
signal cast_interrupted(slot: int, ability: AbilityData)     ## Retroceso/aturdimiento durante la emisión

@export var stats: StatsComponent
@export var equipment: EquipmentComponent
## Habilidades iniciales (se pueden dejar vacías; null = espacio libre).
@export var actives: Array[AbilityData] = [null, null, null, null]
@export var passive: AbilityData

## Enfriamiento restante por habilidad (no por espacio: reequiparla o moverla no lo reinicia).
var _cooldowns := {}   # AbilityData -> segundos


func _ready() -> void:
	actives.resize(SLOT_COUNT)
	for slot in SLOT_COUNT:
		if actives[slot] and actives[slot].is_passive():
			push_warning("AbilityComponent: '%s' es pasiva, no va en un espacio activo" % actives[slot].display_name)
			actives[slot] = null
	if passive and not passive.is_passive():
		push_warning("AbilityComponent: '%s' es activa, no va en el espacio pasivo" % passive.display_name)
		passive = null


func _physics_process(delta: float) -> void:
	for ability in _cooldowns.keys():
		_cooldowns[ability] -= delta
		if _cooldowns[ability] <= 0.0:
			_cooldowns.erase(ability)


## Equipa una activa en un espacio (0-3). null lo vacía. Devuelve false si no es válida.
## Si ya estaba en otro espacio, se mueve (no puede estar dos veces).
func equip_active(slot: int, ability: AbilityData) -> bool:
	if slot < 0 or slot >= SLOT_COUNT or (ability and ability.is_passive()):
		return false
	var previous := find_slot(ability) if ability else -1
	if previous != -1 and previous != slot:
		actives[previous] = null
		ability_equipped.emit(previous, null)
	actives[slot] = ability
	ability_equipped.emit(slot, ability)
	return true


## Equipa la pasiva (solo 1). null la quita.
func equip_passive(ability: AbilityData) -> bool:
	if ability and not ability.is_passive():
		return false
	passive = ability
	ability_equipped.emit(-1, ability)
	return true


func get_active(slot: int) -> AbilityData:
	return actives[slot] if slot >= 0 and slot < SLOT_COUNT else null


## Espacio donde está equipada la habilidad (-1 = no está).
func find_slot(ability: AbilityData) -> int:
	return actives.find(ability)


func get_cooldown_remaining(slot: int) -> float:
	return _cooldowns.get(get_active(slot), 0.0)


## Olvida todos los enfriamientos (para pruebas y al reaparecer).
func reset_cooldowns() -> void:
	_cooldowns.clear()


## Se puede usar: hay habilidad, no está en enfriamiento, el arma cumple y alcanza el recurso.
func can_use(slot: int) -> bool:
	var ability := get_active(slot)
	if ability == null or _cooldowns.has(ability):
		return false
	if stats and stats.effects.is_silenced():   # Silencio
		return false
	if stats and stats.effects.is_rooted() and (ability is ChargeAbility or ability is BlinkAbility):
		return false   # Inmovilización: sin habilidades de movimiento
	return ability.allows_categories(get_hand_categories()) and can_pay(ability)


## Paga el costo (al empezar la emisión). Devuelve false si no alcanza.
func pay_cost(slot: int) -> bool:
	var ability := get_active(slot)
	if ability == null or not can_pay(ability):
		return false
	for pair in ability.get_costs():
		var resource := _effective_resource(pair[0])
		var pool := _pool_for(resource)
		if pool:
			if resource == AbilityData.CostResource.STAMINA:
				stats.pay_stamina(pair[1])
			else:
				pool.spend(pair[1])
	return true


## Inicia el enfriamiento (al salir la habilidad, o al interrumpirse la emisión).
## released = la habilidad salió: la pasiva puede evitar el enfriamiento (Eco arcano).
func start_cooldown(slot: int, released := false) -> void:
	var ability := get_active(slot)
	if ability == null:
		return
	var passive := owner_passive()
	if released and passive and passive.skips_cooldown(ability):
		cooldown_started.emit(slot, 0.0)
		return
	_cooldowns[ability] = ability.get_cooldown(stats.attributes)
	cooldown_started.emit(slot, _cooldowns[ability])


## Tiene que alcanzar para todos sus costos (p. ej. stamina y maná).
func can_pay(ability: AbilityData) -> bool:
	for pair in ability.get_costs():
		var resource := _effective_resource(pair[0])
		var pool := _pool_for(resource)
		if pool == null:
			continue
		if resource == AbilityData.CostResource.HEALTH:
			if pool.current <= pair[1]:   # pagar con vida nunca mata
				return false
		elif resource == AbilityData.CostResource.STAMINA:
			if not stats.can_pay_stamina(pair[1]):   # Voluntad de hierro: el resto con vida
				return false
		elif not pool.can_spend(pair[1]):
			return false
	return true


## Categorías de lo que hay en las manos (sin nada = UNARMED).
func get_hand_categories() -> Array:
	var categories := []
	if equipment:
		for slot in [EquipmentSlot.Slot.MAIN_HAND, EquipmentSlot.Slot.OFF_HAND]:
			var item: HandItemData = equipment.get_item(slot) as HandItemData
			if item:
				categories.append(item.category)
	if categories.is_empty():
		categories.append(HandItemData.Category.UNARMED)
	return categories


func _pool_for(resource: AbilityData.CostResource) -> ResourcePool:
	match resource:
		AbilityData.CostResource.STAMINA: return stats.stamina
		AbilityData.CostResource.MANA: return stats.mana
		AbilityData.CostResource.HEALTH: return stats.health
		AbilityData.CostResource.POSTURE: return stats.poise
	return null


## Pasiva equipada como PassiveAbility (null si no hay).
func owner_passive() -> PassiveAbility:
	return passive as PassiveAbility


## Recurso con que se paga de verdad (Magia de sangre: el maná se paga con vida).
func _effective_resource(resource: AbilityData.CostResource) -> AbilityData.CostResource:
	var p := owner_passive()
	if resource == AbilityData.CostResource.MANA and p and p.pays_mana_with_health():
		return AbilityData.CostResource.HEALTH
	return resource
