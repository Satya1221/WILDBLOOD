extends CanvasLayer
class_name WildbloodHUD

@export var survival_path: NodePath = NodePath("../PlayerSurvival")
@export var map_data_path: NodePath = NodePath("../WorldMapData")
@export var camera_path: NodePath = NodePath("../Player/Camera3D")
@export var player_path: NodePath = NodePath("../Player")

var survival: PlayerSurvival
var map_data: WorldMapData
var camera: Camera3D
var player: WildbloodPlayer
var bars: Dictionary = {}
var map_panel: Control
var inventory_panel: PanelContainer
var inventory_label: Label
var crafting_panel: PanelContainer
var craft_buttons: Dictionary = {}
var crafting: WildbloodCrafting
var touch_craft_button: Button
var touch_wrap_button: Button
var touch_campfire_button: Button
var interaction_label: Label
var interaction_message_label: Label
var touch_gather_button: Button
var map_visible: bool = true
var inventory_visible: bool = true
var vital_labels: Dictionary = {}
var interaction_message_timer: float = 0.0

func _ready() -> void:
	survival = get_node_or_null(survival_path) as PlayerSurvival
	map_data = get_node_or_null(map_data_path) as WorldMapData
	camera = get_node_or_null(camera_path) as Camera3D
	player = get_node_or_null(player_path) as WildbloodPlayer
	_build()
	if survival:
		survival.health_changed.connect(func(value): _update_bar("HEALTH", value))
		survival.stamina_changed.connect(func(value): _update_bar("STAMINA", value))
		survival.hydration_changed.connect(func(value): _update_bar("HYDRATION", value))
	if player:
		player.interaction_hint_changed.connect(_on_interaction_hint_changed)
		player.interaction_message_changed.connect(_on_interaction_message_changed)
		if player.inventory:
			player.inventory.inventory_changed.connect(_refresh_inventory)
		if player.crafting:
			crafting = player.crafting
			crafting.crafting_completed.connect(_on_crafting_completed)
			crafting.crafting_rejected.connect(_on_crafting_rejected)
	_refresh_inventory()

func _process(_delta: float) -> void:
	if survival:
		_update_bar("HEALTH", survival.health)
		_update_bar("STAMINA", survival.stamina)
		_update_bar("HYDRATION", survival.hydration)
	if map_panel:
		map_panel.queue_redraw()
	if interaction_message_timer > 0.0:
		interaction_message_timer -= _delta
		if interaction_message_timer <= 0.0:
			interaction_message_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			map_visible = not map_visible
			map_panel.visible = map_visible
		elif event.keycode == KEY_H:
			visible = not visible
		elif event.keycode == KEY_I:
			inventory_visible = not inventory_visible
			inventory_panel.visible = inventory_visible
		elif event.keycode == KEY_C and crafting_panel:
			crafting_panel.visible = not crafting_panel.visible
		elif event.keycode == KEY_P and map_data and camera:
			map_data.set_waypoint(Vector2(camera.global_position.x, camera.global_position.z) - Vector2(camera.global_basis.z.x, camera.global_basis.z.z) * 100.0)
		elif event.keycode == KEY_X and map_data:
			map_data.clear_waypoint()
		elif event.keycode == KEY_F5:
			if map_data:
				map_data.save_map()
			var current_scene := get_tree().current_scene
			if current_scene and current_scene.has_method("save_game"):
				current_scene.call("save_game")

func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	panel.size = Vector2(320, 184)
	root.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	var title := Label.new()
	title.text = "WILDBOOD / FIELD KIT"
	stack.add_child(title)

	for pair in [["HEALTH", "#d85c56", "health.svg"], ["STAMINA", "#d7b35b", "stamina.svg"], ["HYDRATION", "#55b8d0", "hydration.svg"]]:
		var row := HBoxContainer.new()
		stack.add_child(row)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/icons/" + pair[2])
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		row.add_child(icon)
		var label := Label.new()
		label.text = pair[0]
		label.custom_minimum_size.x = 85
		row.add_child(label)
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = 100
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size.y = 18
		bar.add_theme_color_override("fill_color", Color(pair[1]))
		row.add_child(bar)
		bars[pair[0]] = bar
		var pct := Label.new()
		pct.text = "100"
		pct.custom_minimum_size.x = 34
		pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(pct)
		vital_labels[pair[0]] = pct

	inventory_panel = PanelContainer.new()
	inventory_panel.position = Vector2(24, 220)
	inventory_panel.size = Vector2(320, 132)
	root.add_child(inventory_panel)
	var inventory_stack := VBoxContainer.new()
	inventory_panel.add_child(inventory_stack)
	var inventory_title := Label.new()
	inventory_title.text = "FIELD PACK  •  I TOGGLE"
	inventory_stack.add_child(inventory_title)
	inventory_label = Label.new()
	inventory_label.text = "WOOD  0    STONE  0\nFIBER  0    BERRIES  0\nKNIFE  0  WRAP  0  CAMP  0"
	inventory_stack.add_child(inventory_label)

	crafting_panel = PanelContainer.new()
	crafting_panel.position = Vector2(24, 364)
	crafting_panel.size = Vector2(320, 180)
	crafting_panel.visible = false
	root.add_child(crafting_panel)
	var crafting_stack := VBoxContainer.new()
	crafting_panel.add_child(crafting_stack)
	var crafting_title := Label.new()
	crafting_title.text = "FIELD CRAFTING  •  C TOGGLE"
	crafting_stack.add_child(crafting_title)
	for recipe_data in [
		["stone_knife", "STONE KNIFE  •  2 STONE + 1 FIBER"],
		["herbal_wrap", "HERBAL WRAP  •  2 FIBER + 2 BERRIES"],
		["campfire_kit", "CAMPFIRE KIT  •  4 WOOD + 2 STONE"]
	]:
		var recipe_button := Button.new()
		recipe_button.text = str(recipe_data[1])
		recipe_button.pressed.connect(_on_craft_pressed.bind(str(recipe_data[0])))
		crafting_stack.add_child(recipe_button)
		craft_buttons[recipe_data[0]] = recipe_button

	map_panel = WorldMapPanel.new()
	map_panel.custom_minimum_size = Vector2(230, 230)
	map_panel.anchor_left = 1.0
	map_panel.anchor_right = 1.0
	map_panel.position = Vector2(-254, 28)
	root.add_child(map_panel)
	map_panel.data = map_data
	map_panel.camera = camera

	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 24)
	cross.anchor_left = 0.5
	cross.anchor_right = 0.5
	cross.anchor_top = 0.5
	cross.anchor_bottom = 0.5
	root.add_child(cross)

	var compass := Label.new()
	compass.text = "▲  FIELD COMPASS"
	compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass.anchor_left = 0.35
	compass.anchor_right = 0.65
	compass.anchor_top = 0.03
	compass.anchor_bottom = 0.08
	root.add_child(compass)

	interaction_label = Label.new()
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_label.anchor_left = 0.30
	interaction_label.anchor_right = 0.70
	interaction_label.anchor_top = 0.82
	interaction_label.anchor_bottom = 0.88
	interaction_label.add_theme_font_size_override("font_size", 18)
	interaction_label.visible = false
	root.add_child(interaction_label)

	interaction_message_label = Label.new()
	interaction_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_message_label.anchor_left = 0.25
	interaction_message_label.anchor_right = 0.75
	interaction_message_label.anchor_top = 0.89
	interaction_message_label.anchor_bottom = 0.94
	interaction_message_label.visible = false
	root.add_child(interaction_message_label)

	var hint := Label.new()
	hint.text = "M MAP  •  I PACK  •  C CRAFT  •  Q WRAP  •  F FIRE  •  P WAYPOINT"
	hint.anchor_left = 0.02
	hint.anchor_top = 0.95
	hint.anchor_right = 0.7
	hint.anchor_bottom = 0.99
	root.add_child(hint)

	if OS.has_feature("android") or OS.has_feature("ios"):
		touch_gather_button = Button.new()
		touch_gather_button.text = "GATHER"
		touch_gather_button.anchor_left = 1.0
		touch_gather_button.anchor_top = 1.0
		touch_gather_button.anchor_right = 1.0
		touch_gather_button.anchor_bottom = 1.0
		touch_gather_button.offset_left = -184.0
		touch_gather_button.offset_top = -142.0
		touch_gather_button.offset_right = -24.0
		touch_gather_button.offset_bottom = -76.0
		touch_gather_button.disabled = true
		touch_gather_button.pressed.connect(_on_touch_gather_pressed)
		root.add_child(touch_gather_button)

		touch_craft_button = Button.new()
		touch_craft_button.text = "CRAFT"
		touch_craft_button.anchor_left = 1.0
		touch_craft_button.anchor_top = 1.0
		touch_craft_button.anchor_right = 1.0
		touch_craft_button.anchor_bottom = 1.0
		touch_craft_button.offset_left = -184.0
		touch_craft_button.offset_top = -214.0
		touch_craft_button.offset_right = -24.0
		touch_craft_button.offset_bottom = -148.0
		touch_craft_button.pressed.connect(_on_touch_craft_pressed)
		root.add_child(touch_craft_button)

		touch_wrap_button = Button.new()
		touch_wrap_button.text = "USE WRAP"
		touch_wrap_button.anchor_left = 1.0
		touch_wrap_button.anchor_top = 1.0
		touch_wrap_button.anchor_right = 1.0
		touch_wrap_button.anchor_bottom = 1.0
		touch_wrap_button.offset_left = -184.0
		touch_wrap_button.offset_top = -286.0
		touch_wrap_button.offset_right = -24.0
		touch_wrap_button.offset_bottom = -220.0
		touch_wrap_button.pressed.connect(_on_touch_wrap_pressed)
		root.add_child(touch_wrap_button)

		touch_campfire_button = Button.new()
		touch_campfire_button.text = "PLACE FIRE"
		touch_campfire_button.anchor_left = 1.0
		touch_campfire_button.anchor_top = 1.0
		touch_campfire_button.anchor_right = 1.0
		touch_campfire_button.anchor_bottom = 1.0
		touch_campfire_button.offset_left = -184.0
		touch_campfire_button.offset_top = -358.0
		touch_campfire_button.offset_right = -24.0
		touch_campfire_button.offset_bottom = -292.0
		touch_campfire_button.pressed.connect(_on_touch_campfire_pressed)
		root.add_child(touch_campfire_button)

func _refresh_inventory() -> void:
	if inventory_label == null:
		return
	var inventory: WildbloodInventory
	if player:
		inventory = player.inventory
	if inventory == null:
		inventory_label.text = "Inventory not available"
		_refresh_crafting_buttons()
		return
	inventory_label.text = "WOOD  %d    STONE  %d\nFIBER  %d    BERRIES  %d\nKNIFE  %d  WRAP  %d  CAMP  %d" % [
		inventory.count_item("wood"),
		inventory.count_item("stone"),
		inventory.count_item("fiber"),
		inventory.count_item("berries"),
		inventory.count_item("stone_knife"),
		inventory.count_item("herbal_wrap"),
		inventory.count_item("campfire_kit")
	]
	_refresh_crafting_buttons()
	if touch_wrap_button:
		touch_wrap_button.disabled = inventory.count_item("herbal_wrap") < 1
	if touch_campfire_button:
		touch_campfire_button.disabled = inventory.count_item("campfire_kit") < 1

func _refresh_crafting_buttons() -> void:
	for recipe_id in craft_buttons.keys():
		var button := craft_buttons[recipe_id] as Button
		button.disabled = crafting == null or not crafting.can_craft(str(recipe_id))

func _on_craft_pressed(recipe_id: String) -> void:
	if crafting:
		crafting.craft(recipe_id)
	else:
		_on_interaction_message_changed("Crafting unavailable")

func _on_touch_craft_pressed() -> void:
	if crafting_panel:
		crafting_panel.visible = not crafting_panel.visible

func _on_crafting_completed(_recipe_id: String, output_name: String, amount: int) -> void:
	_on_interaction_message_changed("Crafted %s × %d" % [output_name, amount])
	_refresh_inventory()

func _on_crafting_rejected(message: String) -> void:
	_on_interaction_message_changed(message)

func _on_touch_wrap_pressed() -> void:
	if player:
		player.try_use_herbal_wrap()

func _on_touch_campfire_pressed() -> void:
	if player:
		player.try_place_campfire()

func _on_interaction_hint_changed(text: String) -> void:
	interaction_label.text = text
	interaction_label.visible = not text.is_empty()
	if touch_gather_button:
		touch_gather_button.disabled = text.is_empty()

func _on_interaction_message_changed(text: String) -> void:
	interaction_message_label.text = text
	interaction_message_label.visible = not text.is_empty()
	interaction_message_timer = 2.4

func _on_touch_gather_pressed() -> void:
	if player:
		player.try_interact()

func _update_bar(key: String, value: float) -> void:
	if bars.has(key):
		bars[key].value = value
		vital_labels[key].text = str(roundi(value))
		var color := Color("#d85c56") if value <= 25.0 else (Color("#d7b35b") if value <= 50.0 else Color("#b6c9a4"))
		vital_labels[key].add_theme_color_override("font_color", color)

class WorldMapPanel extends Control:
	var data: WorldMapData
	var camera: Camera3D

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.065, 0.055, 0.95), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.72, 0.58, 0.95), false, 2)
		if data == null:
			return
		var scale_px := size.x / 13.0
		var center := Vector2.ZERO
		if camera:
			center = Vector2(camera.global_position.x, camera.global_position.z)
		var center_cell := Vector2i(floori(center.x / data.cell_size), floori(center.y / data.cell_size))
		for cell in data.explored.keys():
			var point := Vector2(cell.x - center_cell.x, cell.y - center_cell.y)
			var rect := Rect2(size * 0.5 + point * scale_px - Vector2(scale_px * 0.5, scale_px * 0.5), Vector2(scale_px, scale_px))
			draw_rect(rect, Color(0.22, 0.38, 0.27, 0.8), true)
			draw_rect(rect, Color(0.32, 0.46, 0.34, 0.35), false, 1)
		for track in data.tracks:
			var track_position: Vector2 = track.get("position", Vector2.ZERO)
			var point := Vector2(track_position.x - center.x, track_position.y - center.y) / data.cell_size * scale_px + size * 0.5
			if Rect2(Vector2.ZERO, size).has_point(point):
				draw_circle(point, 3, Color("#e4ad6a"))
		if data.waypoint_set:
			var waypoint_position := Vector2(data.waypoint.x - center.x, data.waypoint.y - center.y) / data.cell_size * scale_px + size * 0.5
			draw_circle(waypoint_position, 5, Color("#e5cf67"))
			draw_line(size * 0.5, waypoint_position, Color("#e5cf67"), 2)
		draw_circle(size * 0.5, 5, Color("#f2e8c4"))
		draw_line(size * 0.5, size * 0.5 + Vector2(0, -14), Color("#f2e8c4"), 2)
		draw_string(get_theme_default_font(), Vector2(8, 18), "MAP • DISCOVERED AREA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.92, 0.95, 0.85))
		draw_string(get_theme_default_font(), Vector2(8, size.y - 8), "P waypoint | F5 save", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.72, 0.85, 0.74))
