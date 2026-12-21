class_name MapDef
extends Resource

@export var id: StringName
@export var display_name: String
@export var path_points: PackedVector2Array
@export var starting_lives := 20
@export var starting_money := 0

@export_group("Grade")
@export var grid_size := Vector2i(40, 24)
## Retângulos, em casas, onde é permitido construir.
@export var build_areas: Array[Rect2i] = []
## Casas livres obrigatórias entre unidades.
@export var min_spacing := 1

## Outra semente, outra disposição das casas em volta.
@export var scenery_seed := 11
## Muralha com torres em volta de tudo.
@export var walled := false

@export_group("Ondas")
@export var waves: Array[WaveDef] = []
