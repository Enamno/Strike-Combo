## Nivel del personaje (jugador): experiencia, puntos de atributo y casillas de combo.
##
## - Nivel 1 a MAX_LEVEL (40). Sube solo al completar la experiencia (no se forja como el equipo).
## - Cada nivel da Attributes.POINTS_PER_LEVEL (4) puntos: nivel 40 = 160 puntos en total.
## - El combo tiene 3 casillas; la 4.ª se abre en el nivel 20 y la 5.ª en el 40.
## - Experiencia: monstruos derrotados (la exploración y los descubrimientos vendrán después).
class_name CharacterLevel
extends Resource

signal leveled_up(new_level: int)

const MAX_LEVEL := 40
## Experiencia para pasar del nivel L al siguiente: XP_BASE × XP_GROWTH^(L−1).
## Provisional: 1→2 = 10 comunes; 39→40 ≈ 7400 (≈ 7 jefes de mundo); total ≈ 68 000.
const XP_BASE := 100.0
const XP_GROWTH := 1.12
const BASE_COMBO_SLOTS := 3
## Nivel en que se abre cada casilla extra del combo (4.ª, 5.ª).
const COMBO_SLOT_LEVELS: Array[int] = [20, 40]

@export_range(1, MAX_LEVEL) var level := 1
## Experiencia acumulada hacia el siguiente nivel.
@export var experience := 0.0


static func experience_to_next(from_level: int) -> float:
	return XP_BASE * pow(XP_GROWTH, from_level - 1)


func is_max_level() -> bool:
	return level >= MAX_LEVEL


## Suma experiencia y sube los niveles que alcance (varios de una vez si sobra).
func add_experience(amount: float) -> void:
	if is_max_level() or amount <= 0.0:
		return
	experience += amount
	while not is_max_level() and experience >= experience_to_next(level):
		experience -= experience_to_next(level)
		level += 1
		leveled_up.emit(level)
	if is_max_level():
		experience = 0.0


## Puntos de atributo que da el nivel actual.
func total_points() -> int:
	return level * Attributes.POINTS_PER_LEVEL


## Puntos aún sin repartir, según lo gastado en 'attributes'.
func unspent_points(attributes: Attributes) -> int:
	return maxi(total_points() - attributes.total_points(), 0)


## Casillas del combo disponibles con el nivel actual.
func combo_slots() -> int:
	var slots := BASE_COMBO_SLOTS
	for unlock_level in COMBO_SLOT_LEVELS:
		if level >= unlock_level:
			slots += 1
	return slots
