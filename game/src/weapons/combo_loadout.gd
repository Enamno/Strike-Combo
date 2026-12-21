## Combos que armó el jugador con golpes sueltos: uno por clase de peso
## (HandItemData.WeightClass: ligera, media, pesada). Las armas de alcance no tienen combo.
##
## Golpes disponibles para una clase = los aprendidos de maestros/NPC para esa clase
## + los del combo básico del arma que se está editando.
##
## Reglas de un combo:
## - Cabe en las casillas disponibles (3; 4.ª en nivel 20; 5.ª en nivel 40, ver CharacterLevel).
## - Lleva obligatoriamente un remate (golpe que no encadena) y es el ÚLTIMO: después del
##   remate no se puede poner nada. Puede ser corto: un remate solo también vale.
## - Solo golpes disponibles para la clase del arma.
## Sin combo propio, el arma usa su combo básico (WeaponData.combo).
class_name ComboLoadout
extends Resource

## Clase de peso -> golpes en orden (Array de AttackData).
@export var combos: Dictionary[int, Array] = {}
## Clase de peso -> golpes aprendidos (Array de AttackData).
@export var learned: Dictionary[int, Array] = {}


## "" si el combo es válido; si no, el motivo (para mostrarlo en pantalla).
static func validate(hits: Array, slots: int) -> String:
	if hits.is_empty():
		return "El combo está vacío"
	if hits.size() > slots:
		return "El combo tiene %d golpes y solo hay %d casillas" % [hits.size(), slots]
	for i in hits.size():
		var hit := hits[i] as AttackData
		if hit == null:
			return "La casilla %d está vacía" % (i + 1)
		if hit.is_finisher() and i < hits.size() - 1:
			return "Después del remate no se pueden poner más golpes"
	if not (hits[-1] as AttackData).is_finisher():
		return "El combo debe terminar en un remate"
	return ""


static func has_combo(weapon: WeaponData) -> bool:
	return weapon != null and weapon.weight_class() != HandItemData.WeightClass.RANGED


## Un maestro/NPC enseña un golpe para una clase. Devuelve false si ya se sabía.
func learn_hit(weight_class: HandItemData.WeightClass, hit: AttackData) -> bool:
	var known: Array = learned.get_or_add(weight_class, [])
	if hit == null or hit in known:
		return false
	known.append(hit)
	return true


## Golpes que se pueden poner en el combo de este arma (sin repetir).
## off_hand: con un escudo en la izquierda también se puede usar su remate (Empujón).
func available_hits(weapon: WeaponData, off_hand: HandItemData = null) -> Array:
	if not has_combo(weapon):
		return []
	var hits: Array = []
	var shield_hits: Array = [off_hand.finisher] if off_hand is ShieldData and off_hand.finisher else []
	for source: Array in [weapon.combo, learned.get(weapon.weight_class(), []), shield_hits]:
		for hit in source:
			if not hit in hits:
				hits.append(hit)
	return hits


## ¿El jugador armó un combo propio para la clase de este arma?
func has_custom(weapon: WeaponData) -> bool:
	return has_combo(weapon) and combos.has(weapon.weight_class())


## Guarda el combo de la clase del arma si es válido. Devuelve "" o el motivo del rechazo
## (y no cambia nada).
func set_combo(weapon: WeaponData, hits: Array, slots: int, off_hand: HandItemData = null) -> String:
	if not has_combo(weapon):
		return "Las armas de alcance no tienen combo"
	var error := validate(hits, slots)
	if not error.is_empty():
		return error
	var available := available_hits(weapon, off_hand)
	for hit in hits:
		if not hit in available:
			return "Aún no sabes ese golpe para esta clase de arma"
	combos[weapon.weight_class()] = hits.duplicate()
	return ""


## Vuelve al combo básico de las armas de esa clase.
func clear_combo(weight_class: HandItemData.WeightClass) -> void:
	combos.erase(weight_class)


## Golpes que usa el arma: el combo propio de su clase si hay, si no el básico.
func get_combo(weapon: WeaponData) -> Array:
	if weapon == null:
		return []
	if not has_combo(weapon):
		return weapon.combo
	return combos.get(weapon.weight_class(), weapon.combo)
