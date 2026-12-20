class_name Main
extends Node
## Cria a partida e a liga ao modo de jogo.

const MAP: MapDef = preload("res://data/maps/city01.tres")

var sim: Simulation

@onready var runner: SimRunner = $SimRunner
@onready var window_mode: WindowMode = $WindowMode


func _ready() -> void:
	window_mode.hud.restart_pressed.connect(start_match)
	if OS.has_feature("android") and OS.is_debug_build():
		add_child(PerfLog.new(self))
	start_match()


func start_match() -> void:
	sim = Simulation.new(MAP, randi())
	runner.sim = sim
	runner.speed = 1
	runner.paused = false
	window_mode.setup(sim, runner)
