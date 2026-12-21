class_name SimView
extends Node3D
## Desenha o estado da simulação. Só lê; nunca altera.

var _sim: Simulation
var _runner: SimRunner
var _effects := Effects.new()
var _units: Dictionary[int, UnitView] = {}
## Um Crowd por tipo de inimigo.
var _enemies: Dictionary[StringName, Crowd] = {}
## Os que têm modelo próprio, por id do inimigo.
var _models: Dictionary[int, EnemyModel] = {}
var _terror_rings: Dictionary[float, Crowd] = {}
var _health_back: Crowd
var _health_fill: Crowd
var _corpses: Crowd


func setup(sim: Simulation, runner: SimRunner) -> void:
	_sim = sim
	_runner = runner
	add_child(_effects)
	_corpses = _add_crowd(Look.cylinder(0.5, 0.42, 0.12), Color("3b1d1f"))
	var quad := QuadMesh.new()
	_health_back = _add_crowd(quad, Color("0d0b10"), true)
	_health_fill = _add_crowd(quad, Look.BLOOD, true)
	_runner.ticked.connect(_on_ticked)


func refresh(camera_basis: Basis) -> void:
	_refresh_units(camera_basis)
	_refresh_enemies(camera_basis)
	var corpses: Array[Transform3D] = []
	for corpse in _sim.corpses:
		# Afunda no fim da vida, para avisar que vai sumir.
		var sink := clampf(corpse.ticks_left / 45.0, 0.0, 1.0)
		corpses.append(Transform3D(Basis.from_scale(Vector3(1, maxf(sink, 0.01), 1)), _ground(corpse.pos, 0.1)))
	_corpses.show_at(corpses)


func _refresh_units(camera_basis: Basis) -> void:
	var alive := {}
	var time_scale := _time_scale()
	for unit in _sim.units:
		alive[unit.id] = true
		if not _units.has(unit.id):
			var view := UnitView.new()
			add_child(view)
			view.setup(unit)
			_units[unit.id] = view
		_units[unit.id].update(unit, camera_basis, time_scale)
	for id in _units.keys():
		if not alive.has(id):
			_units[id].queue_free()
			_units.erase(id)


func _refresh_enemies(camera_basis: Basis) -> void:
	var bodies := {}
	var alive := {}
	var rings := {}
	var backs: Array[Transform3D] = []
	var fills: Array[Transform3D] = []
	# A posição entre ticks é a do tick anterior mais a fração já decorrida.
	var lag := (1.0 - _runner.alpha()) / SimTypes.TICK_RATE
	for enemy in _sim.enemies:
		var id := enemy.def.id
		var distance := maxf(0.0, enemy.distance - enemy.speed() * lag)
		var pos := _sim.path.position_at(distance)
		var heading := _sim.path.position_at(distance + 0.3) - pos
		var bob := absf(sin(distance * 3.0)) * 0.12
		var basis := Basis(Vector3.UP, atan2(heading.x, heading.y))
		if enemy.def.model != null:
			alive[enemy.id] = true
			_follow(enemy, distance, lag, Transform3D(basis, _ground(pos)))
		else:
			if not _enemies.has(id):
				_enemies[id] = _create_enemy_crowd(id)
			_append(bodies, id, Transform3D(basis, _ground(pos, bob)))
		if enemy.def.terror_radius > 0.0:
			_append(rings, enemy.def.terror_radius, Transform3D(Basis.IDENTITY, _ground(pos, 0.12)))
		if enemy.hp < enemy.max_hp:
			var ratio := clampf(enemy.hp / enemy.max_hp, 0.0, 1.0)
			var at := _ground(pos, _height(enemy.def) + 0.5)
			backs.append(Transform3D(camera_basis.scaled_local(Vector3(1.3, 0.24, 1)), at))
			var offset := camera_basis * Vector3(-0.6 * (1.0 - ratio), 0, 0.05)
			fills.append(Transform3D(camera_basis.scaled_local(Vector3(maxf(1.2 * ratio, 0.01), 0.14, 1)), at + offset))
	for id in _models.keys():
		var model := _models[id]
		if not is_instance_valid(model):
			_models.erase(id)
		elif model.is_dying():
			model.time_scale = _time_scale()
		elif not alive.has(id):
			model.queue_free()
			_models.erase(id)
	for id in _enemies:
		_enemies[id].show_at(_list(bodies, id))
	for radius in rings:
		if not _terror_rings.has(radius):
			_terror_rings[radius] = _add_crowd(Look.ring(radius, 0.15), Color(0.66, 0.86, 0.92, 0.45), true)
	for radius in _terror_rings:
		_terror_rings[radius].show_at(_list(rings, radius))
	_health_back.show_at(backs)
	_health_fill.show_at(fills)


func _follow(enemy: EnemyState, distance: float, lag: float, at: Transform3D) -> void:
	if not _models.has(enemy.id):
		_models[enemy.id] = EnemyModel.new(enemy.def)
		add_child(_models[enemy.id])
	var model := _models[enemy.id]
	model.transform = at
	if model.follow(enemy, distance, lag):
		_effects.transform_burst(at.origin)


func _time_scale() -> float:
	return 0.0 if _runner.paused else float(_runner.speed)


func _on_ticked() -> void:
	for event in _sim.events:
		match event.kind:
			&"attack":
				_show_attack(event)
			&"death":
				if _models.has(event.enemy_id):
					_models[event.enemy_id].die()
				else:
					_effects.puff(_ground(event.pos), Color("8a6a6a"))
			&"split":
				_effects.transform_burst(_ground(event.pos))
			&"raise":
				_effects.raise(_ground(event.pos))
			&"panic":
				var unit := _sim.find_unit(event.unit_id)
				if unit != null:
					_effects.panic(_ground(unit.center()))
	for unit in _sim.units:
		if _units.has(unit.id) and UnitView.should_toll(unit, _sim.units) and _units[unit.id].toll(_sim.tick):
			_effects.toll(_ground(unit.center()), unit.stat_support_radius(), _runner.speed)


func _show_attack(event: Dictionary) -> void:
	var unit := _sim.find_unit(event.unit_id)
	if unit == null:
		return
	var from := _ground(unit.center(), 1.1)
	if _units.has(unit.id):
		_units[unit.id].attack(event.target_pos)
		from = _units[unit.id].attack_origin(event.target_pos)
	var to := _ground(event.target_pos, 0.6)
	if unit.stat_damage_type() == SimTypes.DamageType.FIRE:
		_effects.flame(from, to, unit.stat_splash())
	else:
		_effects.stake(from, to, unit.stat_damage_type() == SimTypes.DamageType.HOLY)


func _create_enemy_crowd(id: StringName) -> Crowd:
	var color: Color = Look.ENEMIES.get(id, Color.MAGENTA)
	if id == &"apparition":
		return _add_crowd(_enemy_mesh(id), Color(color, 0.7), true)
	return _add_crowd(_enemy_mesh(id), color)


## Junta as peças em uma só malha, porque um MultiMesh desenha apenas uma.
func _enemy_mesh(id: StringName) -> Mesh:
	match id:
		&"armored_demon":
			return _merge([
				[Look.cylinder(0.75, 0.85, 1.5), Vector3(0, 0.8, 0), Vector3.ZERO],
				[Look.sphere(0.42), Vector3(0, 1.75, 0.15), Vector3.ZERO],
				[Look.cylinder(0.16, 0.0, 0.8), Vector3(-0.5, 2.15, 0.1), Vector3(0, 0, 0.5)],
				[Look.cylinder(0.16, 0.0, 0.8), Vector3(0.5, 2.15, 0.1), Vector3(0, 0, -0.5)],
			])
		&"necromancer":
			return _merge([
				[Look.cylinder(0.6, 0.2, 1.8), Vector3(0, 0.9, 0), Vector3.ZERO],
				[Look.cylinder(0.36, 0.0, 0.8), Vector3(0, 2.0, 0), Vector3.ZERO],
				[Look.cylinder(0.06, 0.06, 2.3), Vector3(0.65, 1.15, 0.2), Vector3.ZERO],
				[Look.sphere(0.2), Vector3(0.65, 2.4, 0.2), Vector3.ZERO],
			])
		&"apparition":
			return _merge([
				[Look.cylinder(0.08, 0.5, 1.4), Vector3(0, 1.0, 0), Vector3.ZERO],
				[Look.sphere(0.5), Vector3(0, 1.8, 0), Vector3.ZERO],
			])
	return _merge([
		[Look.cylinder(0.3, 0.38, 0.8), Vector3(0, 0.5, 0), Vector3(0.35, 0, 0)],
		[Look.sphere(0.28), Vector3(0, 1.05, 0.3), Vector3.ZERO],
		[Look.box(Vector3(0.14, 0.14, 0.7)), Vector3(-0.36, 0.75, 0.45), Vector3.ZERO],
		[Look.box(Vector3(0.14, 0.14, 0.7)), Vector3(0.36, 0.75, 0.45), Vector3.ZERO],
	])


func _merge(parts: Array) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		tool.append_from(part[0], 0, Transform3D(Basis.from_euler(part[2]), part[1]))
	return tool.commit()


func _height(def: EnemyDef) -> float:
	if def.model != null:
		return HeroModel.HEIGHT * def.size
	match def.id:
		&"armored_demon", &"necromancer":
			return 2.5
		&"apparition":
			return 2.3
	return 1.4


func _add_crowd(mesh: Mesh, color: Color, unshaded := false) -> Crowd:
	var crowd := Crowd.create(mesh, color, unshaded)
	add_child(crowd)
	return crowd


func _append(groups: Dictionary, key: Variant, transform_to_add: Transform3D) -> void:
	if not groups.has(key):
		var empty: Array[Transform3D] = []
		groups[key] = empty
	groups[key].append(transform_to_add)


func _list(groups: Dictionary, key: Variant) -> Array[Transform3D]:
	var empty: Array[Transform3D] = []
	return groups.get(key, empty)


func _ground(pos: Vector2, height := 0.0) -> Vector3:
	return Vector3(pos.x, height, pos.y)
