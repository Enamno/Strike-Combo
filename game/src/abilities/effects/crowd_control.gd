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
	BLIND,       ## Ceguera: sus golpes pueden fallar
}

const HARD := [Type.STUN, Type.FLINCH, Type.LAUNCH, Type.KNOCKDOWN, Type.KNOCKBACK,
	Type.PULL, Type.SLEEP, Type.FEAR, Type.TAUNT]

@export var type := Type.STUN
@export var duration := 1.0   ## Segundos con Rencor 10 y tenacidad 0
## Distancia (m), altura (m) o % según el tipo. 0 = el tipo no la usa.
@export var strength := 0.0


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
