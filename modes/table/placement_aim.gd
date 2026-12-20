class_name PlacementAim
extends RefCounted
## Decide em que casa a peça na mão vai cair, perdoando o tremor de quem segura.
## Com a cidade grande ou vista de longe, um tremor pequeno na mão vira várias casas.

## Distância, em casas, a partir da qual a mira acompanha a mão sem atraso.
const FREE_MOVE := 3.0
## Quanto a mira anda por quadro quando a mão só treme.
const SLOWEST := 0.06
## A peça encosta em um lugar livre até esta distância, em casas.
const MAGNET := 2.2
## Quanto um vizinho precisa estar mais perto para a peça trocar de casa.
const STICKINESS := 0.5
## Abrir a pinça mexe a mão: ao soltar vale a casa de um instante antes.
const RELEASE_MS := 110

var cell: Vector2i

var _sim: Simulation
var _def: UnitClassDef
var _point := Vector2.INF
## Casas recentes: [instante, casa], da mais antiga para a mais nova.
var _history: Array[Array] = []


func _init(sim: Simulation, def: UnitClassDef) -> void:
	_sim = sim
	_def = def


func update(point: Vector2, now_ms: int) -> void:
	if _point.is_finite():
		var distance := _point.distance_to(point)
		_point = _point.lerp(point, clampf(pow(distance / FREE_MOVE, 2.0), SLOWEST, 1.0))
	else:
		_point = point
	_choose_cell()
	_history.append([now_ms, cell])
	# Guarda só uma casa mais velha que a janela de soltar.
	while _history.size() > 1 and _history[1][0] <= now_ms - RELEASE_MS:
		_history.pop_front()


## A mão saiu de cima da cidade.
func reset() -> void:
	_point = Vector2.INF
	_history.clear()


func is_aiming() -> bool:
	return _point.is_finite()


func is_allowed() -> bool:
	return Placement.refusal(_sim, _def, cell) == &""


func released_cell(now_ms: int) -> Vector2i:
	if _history.is_empty() or _history[0][0] > now_ms - RELEASE_MS:
		return cell
	var before: Vector2i = _history[0][1]
	# Um movimento grande foi de propósito.
	if Vector2(before - cell).length() > FREE_MOVE or Placement.refusal(_sim, _def, before) != &"":
		return cell
	return before


func _choose_cell() -> void:
	var under_hand := Placement.cell_at(_point, _def)
	var best := under_hand
	var best_distance := INF
	var reach := ceili(MAGNET)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			var candidate := under_hand + Vector2i(x, y)
			var distance := _distance_to(candidate)
			if distance <= MAGNET and distance < best_distance and _is_free(candidate):
				best = candidate
				best_distance = distance
	var keeps := _history.size() > 0 and _is_free(cell) and _distance_to(cell) <= best_distance + STICKINESS
	if not keeps or best_distance == INF:
		cell = best


func _distance_to(candidate: Vector2i) -> float:
	return (Vector2(candidate) + Vector2(_def.footprint) / 2.0).distance_to(_point)


## Só o lugar: a falta de dinheiro aparece como recusa, sem empurrar a peça.
func _is_free(candidate: Vector2i) -> bool:
	return _sim.grid.can_place(candidate, _def.footprint, _sim.units) == &""
