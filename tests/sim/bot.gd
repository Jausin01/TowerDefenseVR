class_name Bot
extends RefCounted
## Joga uma partida inteira seguindo um plano de compras, para medir o balanceamento.
##
## O plano é uma lista de letras que se repete:
## P, B, F = colocar Padre, Bispo ou Incendiária; P0, P1, B0... = upgrade desse caminho
## no herói da classe com menos níveis nele.

const CLASSES: Dictionary[String, String] = {
	"P": "res://data/units/priest.tres",
	"B": "res://data/units/bishop.tres",
	"F": "res://data/units/pyro.tres",
}
const MAX_TICKS := 30 * 60 * 40

var sim: Simulation
## Vidas ao fim de cada onda vencida.
var lives_by_wave: Array[int] = []
var panics := 0

var _opening: PackedStringArray
var _cycle: PackedStringArray
var _next := 0
var _rng := RandomNumberGenerator.new()
## Escolhe lugares bons, mas não os melhores, e só compra entre as ondas.
var _careless: bool
var _road: PackedVector2Array
var _cells: Array[Vector2i] = []


func _init(map: MapDef, opening: String, cycle: String, careless := false, rng_seed := 1, difficulty := Difficulty.Level.PENANCE) -> void:
	sim = Simulation.new(map, rng_seed, difficulty)
	_rng.seed = rng_seed
	_opening = opening.split(" ", false)
	_cycle = cycle.split(" ", false)
	_careless = careless
	for i in int(sim.path.length() * 2.0):
		_road.append(sim.path.position_at(i * 0.5))
	for x in map.grid_size.x:
		for y in map.grid_size.y:
			if sim.grid.can_place(Vector2i(x, y), Vector2i(2, 2), []) == &"":
				_cells.append(Vector2i(x, y))


func play() -> Bot:
	while not sim.is_over() and sim.tick < MAX_TICKS:
		var building := sim.state == SimTypes.GameState.BUILDING
		if building or (not _careless and sim.tick % 30 == 0):
			_shop()
		if building:
			sim.apply(Commands.StartWave.new())
		var wave := sim.wave_index
		sim.step()
		for event in sim.events:
			panics += int(event.kind == &"panic")
		if sim.wave_index > wave:
			lives_by_wave.append(sim.lives)
	return self


func won() -> bool:
	return sim.state == SimTypes.GameState.VICTORY


func summary() -> String:
	return "%s vidas %s ouro %d heróis %d pânicos %d tempo %ds" % [
		"VENCEU" if won() else "caiu na %d" % (sim.wave_index + 1), lives_by_wave, sim.money,
		sim.units.size(), panics, sim.tick / SimTypes.TICK_RATE]


func _shop() -> void:
	if _cycle.is_empty() and _next >= _opening.size():
		return
	# Um plano sem mais nada para comprar não pode prender o laço.
	var skipped := 0
	while skipped <= _cycle.size():
		var token := _opening[_next] if _next < _opening.size() else _cycle[(_next - _opening.size()) % _cycle.size()]
		var reason := _place(token) if token.length() == 1 else _upgrade(token)
		if reason == &"no_money":
			return
		_next += 1
		skipped = 0 if reason == &"" else skipped + 1


func _place(token: String) -> StringName:
	var def: UnitClassDef = load(CLASSES[token])
	if sim.money < def.cost:
		return &"no_money"
	var best := Vector2i(-1, -1)
	var best_score := 0.0
	for cell in _cells:
		if sim.grid.can_place(cell, def.footprint, sim.units) != &"":
			continue
		var score := _score(def, Vector2(cell) + Vector2.ONE)
		if _careless:
			score *= _rng.randf_range(0.5, 1.0)
		if score > best_score:
			best_score = score
			best = cell
	return &"no_room" if best_score <= 0.0 else sim.apply(Commands.PlaceUnit.new(def, best)).reason


func _upgrade(token: String) -> StringName:
	var id: StringName = load(CLASSES[token[0]]).id
	var path := token[1].to_int()
	var target: UnitState = null
	for unit in sim.units:
		if unit.def.id == id and unit.next_upgrade(path) != null:
			if target == null or unit.upgrades[path] < target.upgrades[path]:
				target = unit
	return &"maxed" if target == null else sim.apply(Commands.BuyUpgrade.new(target.id, path)).reason


## Quem ataca quer ver muita estrada; quem apoia quer aliados por perto, de preferência sem apoio.
func _score(def: UnitClassDef, center: Vector2) -> float:
	var score := 0.0
	if def.damage > 0.0:
		for point in _road:
			score += float(center.distance_to(point) <= def.attack_range)
		return score
	for unit in sim.units:
		if unit.def.damage > 0.0 and center.distance_to(unit.center()) <= def.support_radius:
			var supported := sim.units.any(func(other: UnitState) -> bool:
				return other.stat_support_courage() > 0.0 and other.center().distance_to(unit.center()) <= other.stat_support_radius())
			score += 0.2 if supported else 1.0
	return score
