## Catálogo de todas las habilidades del juego: carga cada .tres de data/abilities/
## (subcarpetas por atributo). Todas están siempre disponibles para equipar.
class_name AbilityLibrary
extends RefCounted

const ROOT := "res://data/abilities/"
const ATTRIBUTE_ORDER: Array[String] = ["strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"]
const ATTRIBUTE_NAMES := {
	"strength": "Fuerza", "dexterity": "Destreza", "constitution": "Constitución",
	"intelligence": "Inteligencia", "wisdom": "Sabiduría", "charisma": "Carisma",
}


## Todas las habilidades, ordenadas por atributo y nombre.
static func load_all() -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	_scan(ROOT, result)
	result.sort_custom(func(a: AbilityData, b: AbilityData) -> bool:
		var ia := ATTRIBUTE_ORDER.find(a.attribute)
		var ib := ATTRIBUTE_ORDER.find(b.attribute)
		return ia < ib if ia != ib else a.display_name < b.display_name)
	return result


## Solo activas o solo pasivas.
static func load_kind(kind: AbilityData.Kind) -> Array[AbilityData]:
	var result: Array[AbilityData] = []
	result.assign(load_all().filter(func(a: AbilityData) -> bool: return a.kind == kind))
	return result


static func _scan(path: String, into: Array[AbilityData]) -> void:
	for dir in DirAccess.get_directories_at(path):
		_scan(path.path_join(dir), into)
	for file in DirAccess.get_files_at(path):
		file = file.trim_suffix(".remap")   # en el juego exportado los .tres vienen como .remap
		if file.ends_with(".tres") or file.ends_with(".res"):
			var ability := load(path.path_join(file)) as AbilityData
			if ability:
				into.append(ability)
