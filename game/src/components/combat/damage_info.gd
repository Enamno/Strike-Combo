## Un golpe ya calculado por el atacante, antes de las defensas del objetivo.
## Lo crea StatsComponent.roll_damage() y lo entrega la Hitbox a la Hurtbox.
class_name DamageInfo
extends RefCounted

var attack: AttackData        ## Golpe del combo (tiempos, animación)
var amount := 0.0             ## Ataque A (daño físico + bono del arma, × crítico)
var penetration := 0.0        ## Se resta a la armadura del objetivo
var is_critical := false


static func create(attack_data: AttackData, attack_amount: float, pen := 0.0) -> DamageInfo:
	var info := DamageInfo.new()
	info.attack = attack_data
	info.amount = attack_amount
	info.penetration = pen
	return info
