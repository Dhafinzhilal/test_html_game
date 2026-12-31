class_name ScoreBoard
extends VBoxContainer

const EMPTY_NAME := "- - -"
const ROW_GAP := 4

@export var font_size := 44
@export var text_color := Color.BLACK
@export var highlight_color := SketchStyle.RED

func show_scores(mode: GameManager.Mode, highlight := -1) -> void:
	add_theme_constant_override("separation", ROW_GAP)
	for row in get_children():
		row.queue_free()
	var entries := Leaderboard.get_entries(mode)
	for rank in Leaderboard.SIZE:
		var entry: Dictionary = entries[rank] if rank < entries.size() else {}
		_add_row(rank, entry, highlight_color if rank == highlight else text_color)

func _add_row(rank: int, entry: Dictionary, color: Color) -> void:
	var row := HBoxContainer.new()
	add_child(row)
	_add_cell(row, "%d." % (rank + 1), color, HORIZONTAL_ALIGNMENT_LEFT, 0.35)
	_add_cell(row, entry.get("name", EMPTY_NAME), color, HORIZONTAL_ALIGNMENT_LEFT, 1.65)
	_add_cell(row, str(entry.get("score", 0)), color, HORIZONTAL_ALIGNMENT_RIGHT, 1.0)

func _add_cell(row: Control, text: String, color: Color, side: HorizontalAlignment, share: float) -> void:
	var cell := SketchStyle.label(text, font_size, color)
	cell.horizontal_alignment = side
	cell.clip_text = true
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_stretch_ratio = share
	row.add_child(cell)
