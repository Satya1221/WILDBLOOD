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
