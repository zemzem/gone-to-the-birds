class_name SimpleInteractable
extends Area2D
## Reusable Area2D interactable on Layer 4 in group "interactable" (Section 6 & 20).
## Priority: 2 = ground_item, 1 = npc, 0 = object (ties broken by distance).

var prompt_text: String = "Interact"
var priority: int = 0
var on_interact: Callable = Callable()


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 1 << (Config.LAYER_INTERACTABLE - 1)
	collision_mask = 0
	monitoring = false
	monitorable = true


func setup(prompt: String, callback: Callable, box_size: Vector2 = Vector2(16.0, 16.0), prio: int = 0) -> void:
	prompt_text = prompt
	on_interact = callback
	priority = prio
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = box_size
	cs.shape = rect
	add_child(cs)


func get_prompt() -> String:
	return prompt_text


func interact(player: Node) -> void:
	if on_interact.is_valid():
		on_interact.call(player)
