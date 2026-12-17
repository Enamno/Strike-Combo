## Efecto temporal (mejora o debilitación) sobre un personaje: Furia, Piel de hierro,
## Rompeguardias... y más adelante los de Carisma.
##
## Los % están escritos para Amabilidad 10 (0 puntos) y escalan con ella al aplicarse:
## potencia = % × Amabilidad / 10 (ver ActiveEffects.apply). La duración no escala.
## Los % de mejora/desventaja se aplican como porcentaje simple (−30% = ×0,7), no con la
## fórmula simétrica del equipo.
class_name StatusEffect
extends Resource

@export var display_name := ""
@export var duration := 5.0
## Debilitación (borde rojo en el HUD). false = mejora (borde verde).
@export var is_debuff := false
@export var icon: Texture2D

@export_group("Modificadores (% con Amabilidad 10)")
@export var physical_damage_percent := 0.0   ## Daño físico que hace
@export var magic_damage_percent := 0.0      ## Daño mágico que hace (Sobrecarga arcana)
@export var damage_taken_percent := 0.0      ## Daño que recibe (positivo = recibe más)
@export var armor_percent := 0.0             ## Armadura física
@export var attack_speed_percent := 0.0      ## Velocidad de ataque (Frenesí)
@export var move_speed_percent := 0.0        ## Velocidad de movimiento (negativo = ralentiza)
@export var evade_cost_percent := 0.0        ## Costo de stamina de la evasión (−100 = gratis)
@export var health_per_second := 0.0         ## Curación por segundo, también en combate (Regeneración)
@export var shield := 0.0                    ## Absorbe este daño antes que la vida; al agotarse termina

@export_group("Especiales (no escalan)")
@export var no_posture_loss := false         ## Los golpes no le quitan postura
@export var no_flinch := false               ## No sufre retroceso (Inamovible)
## Próximos golpes básicos que atraviesan el bloqueo (se gastan al golpear).
@export var ignore_block_hits := 0

@export_group("Controles suaves (ver CrowdControl)")
@export var rooted := false     ## Inmovilización: no camina, salta, esquiva ni usa habilidades de movimiento
@export var silenced := false   ## Silencio: sin habilidades
@export var disarmed := false   ## Desarme: sin golpes básicos; bloquea solo con los brazos
@export var blinded := false    ## Ceguera: la IA falla todos sus golpes; al jugador se le oscurece la pantalla
