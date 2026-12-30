@tool
class_name GroupData
extends Resource

enum Kind { INTRO, STARTER, STORY }
enum MusicFlow { RETURN_TO_MAIN, SONG_ORDER }

const SHOW_IF := {
	"kind": {
		"ordered_games": [Kind.INTRO],
		"pregame": [Kind.STARTER, Kind.STORY],
		"normal_games": [Kind.STARTER, Kind.STORY],
		"special_games": [Kind.STARTER, Kind.STORY],
		"boss": [Kind.STARTER, Kind.STORY],
		"normal_count": [Kind.STARTER, Kind.STORY],
		"special_every": [Kind.STARTER, Kind.STORY],
		"speed_up_every": [Kind.STARTER, Kind.STORY],
		"speed_step": [Kind.STARTER, Kind.STORY],
		"speed_max": [Kind.STARTER, Kind.STORY],
	},
}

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
@export var speed_up_every := 4
@export var speed_step := 0.1
@export var speed_max := 2.0
@export var transition: TransitionConfig
@export var prep_color := Color(0.06, 0.09, 0.16, 1.0)
@export var prep_time := 1.0
@export var boss_prep_time := 2.0
@export var result_time := 0.6
@export var music_flow := MusicFlow.RETURN_TO_MAIN
@export var start_fade_music := 0.0
@export var fade_transition_music := 0.3
@export var end_fade_music := 1.3

func _validate_property(property: Dictionary) -> void:
	InspectorFilter.apply(self, property, SHOW_IF)
