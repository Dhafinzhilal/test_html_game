class_name GroupData
extends Resource

enum Kind { INTRO, STARTER, STORY }

@export var id: StringName
@export var title := ""
@export var pov := ""
@export var kind := Kind.STORY
@export var ordered_games: Array[PackedScene] = []
@export var pregame: PackedScene
@export var normal_games: Array[PackedScene] = []
@export var special_games: Array[PackedScene] = []
@export var boss: PackedScene
@export var normal_count := 5
@export var special_every := 4
@export var transition: TransitionConfig
@export var prep_color := Color(0.06, 0.09, 0.16, 1.0)
@export var prep_time := 1.0
@export var boss_prep_time := 2.0
@export var result_time := 0.6
