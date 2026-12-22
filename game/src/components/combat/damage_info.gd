## Un golpe ya calculado por el atacante, antes de las defensas del objetivo.
## Lo crea StatsComponent.roll_damage() y lo entrega la Hitbox a la Hurtbox.
class_name DamageInfo
extends RefCounted

var attack: AttackData        ## Golpe del combo (tiempos, animación)
var amount := 0.0             ## Ataque A (sin crítico hasta apply_critical)
var penetration := 0.0        ## Se resta a la armadura del objetivo
var is_critical := false
var crit_multiplier := 1.0    ## Se aplica al final del cálculo (tras habilidad y pasiva)
## Multiplica el daño DESPUÉS de la armadura (p. ej. Empujón de escudo ×0,5): así vale la
## misma fracción de un golpe normal contra cualquier armadura.
var damage_scale := 1.0

enum Type { PHYSICAL, MAGIC }
var type := Type.PHYSICAL      ## Físico: contra armadura física. Mágico: contra defensa mágica

var posture_multiplier := 1.0  ## Multiplica la postura que quita (p. ej. Golpe aplastante ×2)
var force_flinch := false      ## Provoca retroceso aunque el objetivo tenga postura
var ignores_block := false     ## Atraviesa el bloqueo (Rompeguardias)
var armor_ignore := 0.0        ## Fracción de la defensa que se ignora (0,5 = la mitad)
var item_slot := -1            ## Espacio de la pieza que dio el golpe (-1 = mano principal, p. ej. habilidades)


static func create(attack_data: AttackData, attack_amount: float, pen := 0.0) -> DamageInfo:
	var info := DamageInfo.new()
	info.attack = attack_data
	info.amount = attack_amount
	info.penetration = pen
	return info


## Última etapa del cálculo: multiplica por el crítico (una sola vez).
func apply_critical() -> void:
	amount *= crit_multiplier
	crit_multiplier = 1.0
