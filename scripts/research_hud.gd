extends CanvasLayer
class_name ResearchHUD
@export var scanner: PlayerScanner
var panel: PanelContainer
var detail_label: Label
var progress_bar: ProgressBar
var status_label: Label
var scan_button: Button
func _ready() -> void:
    _build_ui()
    if scanner:
        scanner.target_changed.connect(_on_target_changed)
        scanner.scan_started.connect(_on_scan_started)
        scanner.scan_cancelled.connect(_on_scan_cancelled)
        scanner.scan_completed.connect(_on_scan_completed)
    _set_status("Aim at wildlife to identify it.")
func _process(_delta: float) -> void:
    if scanner and scanner.research_manager: progress_bar.value = scanner.research_manager.progress * 100.0
func _build_ui() -> void:
    panel = PanelContainer.new()
    panel.anchor_left = 0.68; panel.anchor_top = 0.68; panel.anchor_right = 0.97; panel.anchor_bottom = 0.97
    add_child(panel)
    var box := VBoxContainer.new(); panel.add_child(box)
    var title := Label.new(); title.text = "FIELD RESEARCH"; box.add_child(title)
    detail_label = Label.new(); detail_label.text = "No target"; detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; box.add_child(detail_label)
    progress_bar = ProgressBar.new(); progress_bar.max_value = 100; progress_bar.value = 0; box.add_child(progress_bar)
    status_label = Label.new(); box.add_child(status_label)
    scan_button = Button.new(); scan_button.text = "SCAN (F)"; scan_button.pressed.connect(_on_scan_button_pressed); box.add_child(scan_button)
func _on_target_changed(target: Node3D, profile: Dictionary) -> void:
    if target == null:
        detail_label.text = "No target in reticle"; scan_button.disabled = true; return
    detail_label.text = str(profile.get("display_name", "Unknown")) + "\n" + str(profile.get("field_notes", ""))
    scan_button.disabled = false; _set_status("Target acquired. Hold position and scan.")
func _on_scan_button_pressed() -> void:
    if scanner and scanner.begin_scan(): _set_status("Observing... keep target in range.")
    else: _set_status("Unable to start scan. Check target and distance.")
func _on_scan_started(_target: Node3D) -> void: _set_status("Scan in progress.")
func _on_scan_cancelled() -> void: _set_status("Scan cancelled.")
func _on_scan_completed(species_id: String) -> void: _set_status("Recorded: " + species_id)
func _set_status(message: String) -> void:
    if status_label: status_label.text = message
