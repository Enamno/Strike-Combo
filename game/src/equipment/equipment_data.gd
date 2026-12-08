## Base de todo lo que se puede equipar (armas, escudos, armaduras).
class_name EquipmentData
extends Resource

@export var display_name := ""
@export var weight := 0.0          ## Suma al peso total; más peso = menos agilidad
@export var scene: PackedScene     ## Visual que se coloca en el socket del espacio
