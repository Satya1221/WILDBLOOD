extends CanvasLayer
class_name ResearchJournalUI

@export var research_manager: Node
var root_panel: PanelContainer
var entries_label: Label
var toggle_button: Button
var open: bool = false

func _ready() -> void:
    _build()
    refresh()
    _set_open(false)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J:
        _set_open(not open)
        refresh()

func _build() -> void:
    toggle_button = Button.new()
    toggle_button.text = "J — JOURNAL"
    toggle_button.anchor_left = 0.02
    toggle_button.anchor_top = 0.04
    toggle_button.anchor_right = 0.16
    toggle_button.anchor_bottom = 0.10
    toggle_button.pressed.connect(_toggle)
    add_child(toggle_button)

    root_panel = PanelContainer.new()
    root_panel.anchor_left = 0.12
    root_panel.anchor_top = 0.12
    root_panel.anchor_right = 0.88
    root_panel.anchor_bottom = 0.88
    add_child(root_panel)

    var column := VBoxContainer.new()
    root_panel.add_child(column)
    var heading := Label.new()
    heading.text = "FIELD JOURNAL / DISCOVERIES"
    column.add_child(heading)
    entries_label = Label.new()
    entries_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(entries_label)
    var close_button := Button.new()
    close_button.text = "Close"
    close_button.pressed.connect(func(): _set_open(false))
    column.add_child(close_button)

func _toggle() -> void:
    _set_open(not open)
    refresh()

func _set_open(value: bool) -> void:
    open = value
    if root_panel: root_panel.visible = open

func refresh() -> void:
    if entries_label == null: return
    if research_manager == null:
        entries_label.text = "Research manager is not connected."
        return
    var records: Dictionary = research_manager.research
    if records.is_empty():
        entries_label.text = "No discoveries recorded yet. Observe wildlife to add entries."
        return
    var lines: PackedStringArray = []
    for species_id in records.keys():
        var entry: Dictionary = records[species_id]
        lines.append("%s\nObservations: %s\nFirst recorded: %s\nLast recorded: %s" % [
            species_id,
            str(entry.get("observations", 0)),
            str(entry.get("first_seen", "unknown")),
            str(entry.get("last_observed", "unknown"))
        ])
        lines.append("----------------")
    entries_label.text = "\n".join(lines)
