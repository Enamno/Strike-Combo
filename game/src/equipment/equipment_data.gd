## Base de todo lo que se puede equipar (armas, escudos, armaduras).
class_name EquipmentData
extends Resource

@export var display_name := ""
@export var weight := 0.0          ## Suma al peso total; más peso = menos agilidad
@export var scene: PackedScene     ## Visual que se coloca en el socket del espacio

## Puntos por estadística que da la pieza: nombre del método de Attributes -> puntos.
## 1 punto = 1 punto de nivel (+1 daño físico, +10 salud...). Los negativos restan con la
## fórmula simétrica. Presupuesto de armas: docs/Balance - Sheet2.pdf.
@export var stat_points: Dictionary[StringName, int] = {}
