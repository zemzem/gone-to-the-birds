class_name TaskDef
extends Resource
## Data-driven task definition Resource stored in res://data/tasks/ (Section 15).

@export var id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var source: String = "tutorial" # tutorial, board, npc
@export var event: String = ""
@export var target_id: String = ""
@export var required: int = 1
@export var reward_coins: int = 0
@export var reward_items: Dictionary = {}
@export var giver_npc: String = ""
@export var expires_in_days: int = 0
@export var order_index: int = 0
