extends Resource
@export var display_name: String
@export var food: String
@export var cloak: PackedStringArray
@export var eyes: Color
@export var model: Script
@export var portrait: Texture2D
@export var habitat: String
@export var home: Vector3
@export var hover_height := 1.27
@export var shiny_name: String
@export var theme: String
@export var relic: String
@export var clue: String
@export var relic_position: Vector3
@export var question_group: String

# UI names only. Full names still identify models, questions and existing saves.
const SHORT_NAMES := {
	"Veertienduizendijspeer":"IJspeer",
	"SpiralButterfly":"Spiralwing",
	"AeroCoreWing":"AeroWing",
	"ZephyrAeroWing":"ZephyrWing",
	"InfernoSpiral":"Inferno",
	"SolarVortexSwirl":"SolarSwirl",
	"AuroraVortexSwirl":"AuroraSwirl",
	"Cerebrarix Zilver":"Cerebrarix",
	"Flarelotus Zilver":"Zilverlotus",
}

static func short_name(full_name: String) -> String:
	var first := full_name.get_slice(" ",0)
	if SHORT_NAMES.has(full_name):
		return SHORT_NAMES[full_name]
	return str(SHORT_NAMES.get(first,first))+full_name.substr(first.length())
