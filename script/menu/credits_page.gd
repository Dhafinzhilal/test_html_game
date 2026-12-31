extends Control

signal closed

const TEXT_FONT: Font = preload("res://source/asset/font/GloriaHallelujah.ttf")
const HEADING_SIZE := 52
const TEXT_SIZE := 26
const SMALL_SIZE := 18
const LINK_SIZE := Vector2(160.0, 84.0)

const CREDITS: Array[Dictionary] = [
	{"title": "GAME", "text": "Drawn and made by Dhafin."},
	{"title": "MUSIC", "text": "\"Hamster Haven\" (c) 2024 by Aila Scott, CC BY 4.0. Shortened.", "link": "https://ailascott.com"},
	{"text": "\"Wacky Wobblings\" by Fupi, CC0. Rearranged into short parts.", "link": "https://opengameart.org/content/wacky-wobblings"},
	{"text": "\"Forgiveness\", \"Which Cup\", \"Hi Cycle\", \"Fast Food\", \"Annoying\", \"Goofus Doofus\", \"Four Square\", \"Ditty\", \"Hallow\", \"Wayfinding\" and \"Basement\" by Studio Meow Meow, CC BY 4.0. Shortened, mono, pitch, tempo and volume adjusted.", "link": "https://thricedotted.itch.io/looptober-variety-pack-2021"},
	{"title": "SOUND", "text": "\"Slide whistle down 01\" by Joe DeShon, CC BY 3.0. Trimmed, reversed, time-stretched.", "link": "https://freesound.org/s/79671/"},
	{"text": "\"Party Blower Sounds\" by funisfun8, CC0.", "link": "https://freesound.org/s/332172/"},
	{"title": "FONTS", "text": "Gloria Hallelujah by Kimberly Geswein, SIL Open Font License 1.1.", "link": "https://openfontlicense.org"},
	{"text": "Okcok, public domain. Punctuation adjusted.", "link": "https://www.fontspace.com/okcok-font-f17683"},
	{"title": "TEXTURE", "text": "Paper texture designed by benzoix - Magnific.com", "link": "https://www.magnific.com"},
	{"title": "PHOTOS", "text": "\"Bawang goreng\" by Sakurai Midori, CC BY 3.0. Cut out and resized.", "link": "https://commons.wikimedia.org/wiki/File:Bawang_goreng.JPG"},
	{"text": "Night sky by Joshua Tree National Park, public domain. Meadows and wood from Poly Haven and tiles from ambientCG, CC0. Other food and kitchen photos from Wikimedia Commons, CC0 or public domain.", "link": "https://commons.wikimedia.org"},
	{"title": "LICENSES", "text": "CC BY 4.0: free to share and adapt, with credit.", "link": "https://creativecommons.org/licenses/by/4.0/"},
	{"text": "CC BY 3.0: free to share and adapt, with credit.", "link": "https://creativecommons.org/licenses/by/3.0/"},
	{"title": "ENGINE", "text": "Made with Godot Engine, MIT license. Portions of this software are (c) The FreeType Project (www.freetype.org). All rights reserved.", "link": "https://godotengine.org/license"},
]

@onready var _rows: VBoxContainer = $Scroll/Rows

func _ready() -> void:
	for credit in CREDITS:
		_add_credit(credit)
	_add_text(_rows, _join_lines(Engine.get_license_text()), SMALL_SIZE)
	$Back.pressed.connect(closed.emit)

func _add_credit(credit: Dictionary) -> void:
	if credit.has("title"):
		var heading := SketchStyle.label(credit.title, HEADING_SIZE)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_rows.add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	_rows.add_child(row)
	_add_text(row, credit.text, TEXT_SIZE)
	if credit.has("link"):
		_add_link(row, credit.link)

func _add_text(parent: Control, text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", TEXT_FONT)
	label.add_theme_constant_override("line_spacing", -roundi(font_size * 0.5))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)

func _add_link(parent: Control, link: String) -> void:
	var button := SketchButton.new()
	button.text = "OPEN"
	button.custom_minimum_size = LINK_SIZE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.add_theme_font_size_override("font_size", 36)
	button.pressed.connect(OS.shell_open.bind(link))
	parent.add_child(button)

func _join_lines(text: String) -> String:
	return "\n\n".join(Array(text.split("\n\n")).map(func(part: String) -> String: return part.replace("\n", " ")))
