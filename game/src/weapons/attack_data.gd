## Datos de UN golpe (un eslabón del combo). Un archivo .tres por golpe en data/attacks/.
##
## Línea de tiempo de un golpe:
##   [ startup ] -> [ active ] -> [ recovery ]
##                  hitbox ON     vulnerable; pedir el siguiente golpe en los primeros
##                                'combo_window' s lo encadena al terminar la recuperación
## Base para todas las armas: 0,35 + 0,1 + 0,55 = 1 s por golpe (1 golpe/s).
class_name AttackData
extends Resource

enum Motion { SWING, THRUST, OVERHEAD, UPPERCUT, SPIN }

## El daño, el costo de stamina y la postura salen de los atributos + bono del arma
## (todos los golpes del combo pegan igual; cambian los tiempos y la animación).

## Nombre que ve el jugador en el editor de combos.
@export var display_name := ""

@export_group("Tiempos (segundos)")
@export var startup_time := 0.2
@export var active_time := 0.12
@export var recovery_time := 0.4
@export var combo_window := 0.25

@export_group("Movimiento")
@export var lunge_speed := 3.0   ## Avance durante startup y active

@export_group("Animación del brazo")
## SWING: barrido horizontal de swing_from a swing_to (grados; negativo = hacia afuera del brazo).
## THRUST: golpe recto hacia adelante (puñetazo, estocada).
## OVERHEAD: golpe vertical de arriba hacia abajo (remate).
## UPPERCUT: gancho ascendente, de abajo hacia arriba (lanza al aire).
## SPIN: giro de 360° con el brazo extendido; golpea a todos alrededor.
@export var motion := Motion.SWING
@export var swing_from_degrees := -70.0
@export var swing_to_degrees := 70.0
@export var elbow_bend_degrees := 0.0   ## Codo doblado durante el barrido (p. ej. gancho)


@export_group("Daño")
## Multiplica el daño del golpe tras la armadura (y la postura que quita, que sale del daño).
@export var damage_multiplier := 1.0
## Multiplica la postura que quita, aparte del daño (p. ej. Empujón de escudo).
@export var posture_multiplier := 1.0


@export_group("Control de masas")
## Control que aplica este golpe (p. ej. Repulsión en el remate). Regla de los golpes de
## combo: solo funciona si el objetivo no tiene postura (vulnerable) y el golpe no fue bloqueado.
@export var crowd_control: CrowdControl


## Remate: no encadena; cierra el combo (nada puede ir después).
func is_finisher() -> bool:
	return combo_window <= 0.0


func get_total_time() -> float:
	return startup_time + active_time + recovery_time
