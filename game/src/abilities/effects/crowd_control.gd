## Control de masas que se aplica a un objetivo (habilidades, golpes de combo...).
##
## Duros: el objetivo no puede actuar. Suaves: puede actuar, pero limitado.
## - La TENACIDAD del objetivo reduce la duración: d × 100 / (100 + tenacidad).
##   Excepción: el retroceso (no le afecta la tenacidad).
## - El RENCOR del lanzador escala la potencia (distancia, altura, %) — y la duración en los
##   controles que solo tienen duración (Aturdimiento, Sueño...) —: × Rencor / 10.
## - Balance: duro 100% = 1 s; suave = fracción (30% ralentización × 3 s = 90%).
class_name CrowdControl
extends Resource

enum Type {
	# Duros
	STUN,        ## Aturdimiento: quieto, sin acciones
	FLINCH,      ## Retroceso: interrupción corta con empuje
	LAUNCH,      ## Levantamiento: al aire hasta caer
	KNOCKDOWN,   ## Derribo: al suelo, debe levantarse
	KNOCKBACK,   ## Repulsión: lanzado hacia atrás varios metros
	PULL,        ## Atracción: arrastrado hacia el lanzador
	SLEEP,       ## Sueño: sin acciones; despierta al recibir daño
	FEAR,        ## Miedo: huye del lanzador
	TAUNT,       ## Provocación: obligado a atacar al lanzador
	# Suaves
	SLOW,        ## Ralentización: −% velocidad de movimiento
	ROOT,        ## Inmovilización: no se mueve, sí ataca y bloquea
	SILENCE,     ## Silencio: sin habilidades
	DISARM,      ## Desarme: sin golpes básicos ni bloqueo con arma
	BLIND,       ## Ceguera: al aplicarse provoca retroceso; la IA falla todos sus golpes y al jugador se le oscurece la pantalla
}

const HARD := [Type.STUN, Type.FLINCH, Type.LAUNCH, Type.KNOCKDOWN, Type.KNOCKBACK,
	Type.PULL, Type.SLEEP, Type.FEAR, Type.TAUNT]

@export var type := Type.STUN
@export var duration := 1.0   ## Segundos con Rencor 10 y tenacidad 0
## Distancia (m), altura (m) o % según el tipo. 0 = el tipo no la usa.
@export var strength := 0.0


## Nombres para el HUD (cuadros de efectos) de los controles suaves.
const SOFT_NAMES := {Type.SLOW: "Ralentizado", Type.ROOT: "Inmovilizado",
	Type.SILENCE: "Silenciado", Type.DISARM: "Desarmado", Type.BLIND: "Ciego"}

var _status: StatusEffect   ## Efecto temporal de este control (suaves), creado al primer uso


## Los controles suaves se aplican como efecto temporal (debilitación en el HUD).
## Ralentización: −strength % de velocidad (× Rencor / 10 al aplicarse, ver ActiveEffects).
## La misma fuente con el mismo control lo renueva en vez de acumularlo.
func status_effect() -> StatusEffect:
	if _status == null:
		_status = StatusEffect.new()
		_status.display_name = SOFT_NAMES.get(type, "")
		_status.is_debuff = true
		_status.move_speed_percent = -strength if type == Type.SLOW else 0.0
		_status.rooted = type == Type.ROOT
		_status.silenced = type == Type.SILENCE
		_status.disarmed = type == Type.DISARM
		_status.blinded = type == Type.BLIND
	return _status


func is_hard() -> bool:
	return type in HARD


func ignores_tenacity() -> bool:
	return type == Type.FLINCH


## ¿La duración escala con Rencor? (los que no tienen otra potencia)
func duration_scales_with_spite() -> bool:
	return strength <= 0.0


## Duración final en el objetivo.
func effective_duration(spite: float, tenacity: float) -> float:
	var d := duration * (spite / 10.0 if duration_scales_with_spite() else 1.0)
	return d if ignores_tenacity() else StatFormulas.diminish(d, tenacity)


## Potencia final (distancia, altura o %).
func effective_strength(spite: float) -> float:
	return strength * spite / 10.0
