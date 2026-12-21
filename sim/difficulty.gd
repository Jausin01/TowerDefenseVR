class_name Difficulty
## As três dificuldades. Penitência é o jogo como foi balanceado.

enum Level { PENANCE, TRIAL, MARTYRDOM }

## Chaves de texto.
const NAMES: Dictionary[int, String] = {
	Level.PENANCE: "DIFFICULTY_PENANCE",
	Level.TRIAL: "DIFFICULTY_TRIAL",
	Level.MARTYRDOM: "DIFFICULTY_MARTYRDOM",
}
## Multiplica a vida dos inimigos.
const HEALTH: Dictionary[int, float] = {Level.PENANCE: 1.0, Level.TRIAL: 1.2, Level.MARTYRDOM: 1.3}
## Multiplica as vidas da cidade.
const LIVES: Dictionary[int, float] = {Level.PENANCE: 1.0, Level.TRIAL: 0.75, Level.MARTYRDOM: 0.5}


static func lives(map: MapDef, level: int) -> int:
	return maxi(1, roundi(map.starting_lives * LIVES[level]))
