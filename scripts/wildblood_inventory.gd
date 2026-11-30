extends Node
class_name WildbloodInventory

signal inventory_changed

@export_range(1, 100) var slot_limit: int = 24
@export_range(1, 999) var max_stack_size: int = 99
var items: Dictionary = {}

func can_add_item(item_id: String, amount: int = 1) -> bool:
	if item_id.strip_edges().is_empty() or amount <= 0:
		return false
	if amount > max_stack_size:
		return false
	if items.has(item_id):
		return int(items[item_id]) + amount <= max_stack_size
	return items.size() < slot_limit

func add_item(item_id: String, amount: int = 1) -> bool:
	if not can_add_item(item_id, amount):
		return false
	items[item_id] = int(items.get(item_id, 0)) + amount
	inventory_changed.emit()
	return true

func remove_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or int(items.get(item_id, 0)) < amount:
		return false
	var remaining := int(items[item_id]) - amount
	if remaining == 0:
		items.erase(item_id)
	else:
		items[item_id] = remaining
	inventory_changed.emit()
	return true

func count_item(item_id: String) -> int:
	return int(items.get(item_id, 0))

func has_item(item_id: String, amount: int = 1) -> bool:
	return amount > 0 and count_item(item_id) >= amount

func clear() -> void:
	items.clear()
	inventory_changed.emit()

func apply_recipe(costs: Dictionary, output_id: String, output_amount: int = 1) -> bool:
	if output_id.strip_edges().is_empty() or output_amount <= 0 or output_amount > max_stack_size:
		return false
	var next_items: Dictionary = items.duplicate(true)
	for key in costs.keys():
		var item_id := str(key)
		var cost := int(costs[key])
		if cost <= 0 or int(next_items.get(item_id, 0)) < cost:
			return false
		var remaining := int(next_items[item_id]) - cost
		if remaining == 0:
			next_items.erase(item_id)
		else:
			next_items[item_id] = remaining
	if next_items.has(output_id):
		if int(next_items[output_id]) + output_amount > max_stack_size:
			return false
	elif next_items.size() >= slot_limit:
		return false
	next_items[output_id] = int(next_items.get(output_id, 0)) + output_amount
	items = next_items
	inventory_changed.emit()
	return true

func serialize() -> Dictionary:
	return {"items": items.duplicate(true)}

func deserialize(data: Dictionary) -> void:
	items.clear()
	var incoming: Variant = data.get("items", {})
	if incoming is Dictionary:
		for key in incoming.keys():
			var item_id := str(key).strip_edges()
			var amount := int(incoming[key])
			if item_id.is_empty() or amount <= 0:
				continue
			if items.size() >= slot_limit:
				break
			items[item_id] = mini(amount, max_stack_size)
	inventory_changed.emit()
