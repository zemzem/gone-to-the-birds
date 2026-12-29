class_name NpcDef
extends Resource
## Data-driven bird villager definition Resource stored in res://data/npcs/ (Section 14).

@export var id: String = ""
@export var display_name: String = ""
@export var species: String = ""
@export var art_key: String = ""
@export var primary_colour: Color = Color.WHITE
@export var accent_colour: Color = Color.WHITE
@export var beak_colour: Color = Color.ORANGE
@export var roof_colour: Color = Color.RED
@export var personality: String = "cheerful" # cheerful, gruff, dreamy, jovial, warm
@export var likes: PackedStringArray = PackedStringArray()
@export var dislikes: PackedStringArray = PackedStringArray()
@export_multiline var persona_prompt: String = ""
@export var dialogue: Dictionary = {}
