## Datos de UNA habilidad (activa o pasiva). Un archivo .tres por habilidad en data/abilities/.
##
## - Todas están siempre desbloqueadas; el jugador equipa 4 activas (teclas 1-4) y 1 pasiva.
## - Cada habilidad define su propio costo (stamina, maná, vida, postura o nada).
## - El enfriamiento y el tiempo de emisión se reducen con Inteligencia (StatFormulas.diminish).
## - Durante la emisión el personaje se mueve lento; un retroceso o aturdimiento la interrumpe.
## - Sale hacia donde mira el personaje (sin fijar objetivo).
class_name AbilityData
extends Resource

enum Kind { ACTIVE, PASSIVE }
enum CostResource { NONE, STAMINA, MANA, HEALTH, POSTURE }

@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
## Atributo al que pertenece (solo para organizar y mostrar).
@export_enum("strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma") var attribute := "strength"
@export var kind := Kind.ACTIVE

@export_group("Costo")
@export var cost_resource := CostResource.NONE
@export var cost_amount := 0.0

@export_group("Tiempos (segundos, antes de reducciones)")
@export var cooldown := 0.0
@export var cast_time := 0.0
## Velocidad de movimiento durante la emisión (fracción de la normal).
@export_range(0.0, 1.0) var cast_move_multiplier := 0.4

@export_group("Requisitos")
## Categorías de arma que permiten usarla (en cualquier mano). Vacío = cualquiera.
@export var required_categories: Array[HandItemData.Category] = []


## Efecto de la habilidad al terminar la emisión. Cada habilidad es una subclase
## (src/abilities/<atributo>/) que sobrescribe este método. Sale hacia caster.get_attack_direction().
func activate(_caster: Character) -> void:
	pass


func is_passive() -> bool:
	return kind == Kind.PASSIVE


## Enfriamiento real según la reducción de enfriamiento (Inteligencia).
func get_cooldown(attributes: Attributes) -> float:
	return StatFormulas.diminish(cooldown, attributes.cooldown_reduction())


## Tiempo de emisión real según la velocidad de emisión (Inteligencia).
func get_cast_time(attributes: Attributes) -> float:
	return StatFormulas.diminish(cast_time, attributes.cast_speed())


## true si alguna de las categorías en las manos cumple el requisito.
func allows_categories(in_hands: Array) -> bool:
	if required_categories.is_empty():
		return true
	for category in in_hands:
		if category in required_categories:
			return true
	return false
