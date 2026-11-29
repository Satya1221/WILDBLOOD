extends Node3D

# Scaffold preview. Merge the material technique into M0's existing streamed terrain.
func _ready() -> void:
    var light := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
    if light: light.shadow_enabled = true
