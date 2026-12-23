## Aspecto elegido por el jugador (cuerpo de hombre o mujer), guardado entre partidas.
class_name PlayerAppearance
extends RefCounted

const HAIR := {
	CharacterModel.Sex.MALE: "Hair_SimpleParted",
	CharacterModel.Sex.FEMALE: "Hair_Long",
}

## Las pruebas usan otro archivo para no pisar el del jugador.
static var settings_path := "user://appearance.cfg"


static func load_sex() -> CharacterModel.Sex:
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return CharacterModel.Sex.MALE
	return CharacterModel.Sex.FEMALE if file.get_value("appearance", "sex", 0) == 1 else CharacterModel.Sex.MALE


static func save_sex(sex: CharacterModel.Sex) -> void:
	var file := ConfigFile.new()
	file.set_value("appearance", "sex", sex)
	file.save(settings_path)


static func apply(model: CharacterModel, sex: CharacterModel.Sex) -> void:
	model.set_appearance(sex, HAIR[sex])
