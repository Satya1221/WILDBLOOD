extends Node
class_name WildbloodCrafting

signal crafting_completed(recipe_id: String, output_name: String, amount: int)
signal crafting_rejected(message: String)

@export var inventory_path: NodePath = NodePath("../Inventory")
var inventory: WildbloodInventory

const RECIPES: Dictionary = {
	"stone_knife": {
		"name": "Stone Knife",
		"cost": {"stone": 2, "fiber": 1},
		"output": "stone_knife",
		"amount": 1
	},
	"herbal_wrap": {
		"name": "Herbal Wrap",
		"cost": {"fiber": 2, "berries": 2},
		"output": "herbal_wrap",
		"amount": 1
	},
	"campfire_kit": {
		"name": "Campfire Kit",
		"cost": {"wood": 4, "stone": 2},
		"output": "campfire_kit",
		"amount": 1
	}
}

func _ready() -> void:
	inventory = get_node_or_null(inventory_path) as WildbloodInventory

func can_craft(recipe_id: String) -> bool:
	if inventory == null:
		return false
	var recipe: Dictionary = RECIPES.get(recipe_id, {})
	if recipe.is_empty():
		return false
	var costs: Dictionary = recipe.get("cost", {})
	for item_id in costs.keys():
		if not inventory.has_item(str(item_id), int(costs[item_id])):
			return false
	return true

func craft(recipe_id: String) -> bool:
	if inventory == null:
		crafting_rejected.emit("Inventory unavailable")
		return false
	var recipe: Dictionary = RECIPES.get(recipe_id, {})
	if recipe.is_empty():
		crafting_rejected.emit("Unknown recipe")
		return false
	if not can_craft(recipe_id):
		crafting_rejected.emit("Not enough materials")
		return false
	var output_id := str(recipe.get("output", ""))
	var amount := int(recipe.get("amount", 1))
	if not inventory.apply_recipe(recipe.get("cost", {}), output_id, amount):
		crafting_rejected.emit("Pack full or output stack limit reached")
		return false
	crafting_completed.emit(recipe_id, str(recipe.get("name", output_id)), amount)
	return true
