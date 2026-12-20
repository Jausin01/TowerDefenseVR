class_name Targeting


## O inimigo vivo mais avançado no caminho dentro do alcance, ou null.
static func first_in_range(center: Vector2, attack_range: float, enemies: Array[EnemyState], path: SimPath) -> EnemyState:
	var best: EnemyState = null
	for enemy in enemies:
		if not enemy.alive or (best != null and enemy.distance <= best.distance):
			continue
		if center.distance_to(enemy.position(path)) <= attack_range:
			best = enemy
	return best
