## Rango de un monstruo: define la experiencia que da al ser derrotado.
## La experiencia depende SOLO del monstruo (no del nivel del jugador): cada zona tiene
## monstruos más o menos fuertes y el jugador es libre de ir a cualquiera.
## Valores provisionales (1 común = 10).
class_name MonsterRank
extends RefCounted

enum Rank { COMMON, ELITE, SUB_BOSS, BOSS, WORLD_BOSS }

const EXPERIENCE := {
	Rank.COMMON: 10.0,
	Rank.ELITE: 30.0,
	Rank.SUB_BOSS: 100.0,
	Rank.BOSS: 300.0,
	Rank.WORLD_BOSS: 1000.0,
}


static func experience(rank: Rank) -> float:
	return EXPERIENCE.get(rank, 0.0)
