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

@export_group("Modificadores (% con Amabilidad 10)")
@export var physical_damage_percent := 0.0   ## Daño físico que hace
@export var damage_taken_percent := 0.0      ## Daño que recibe (positivo = recibe más)
@export var armor_percent := 0.0             ## Armadura física

@export_group("Especiales (no escalan)")
@export var no_posture_loss := false         ## Los golpes no le quitan postura
## Próximos golpes básicos que atraviesan el bloqueo (se gastan al golpear).
@export var ignore_block_hits := 0
