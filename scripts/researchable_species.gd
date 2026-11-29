extends Node3D
class_name ResearchableSpecies
@export var species_id: String = "unknown_species"
@export var display_name: String = "Unidentified organism"
@export_multiline var field_notes: String = "No field notes available."
@export var scan_difficulty: float = 1.0
@export var discovery_reward: int = 10
func _ready() -> void: add_to_group("research_targets")
func get_research_profile() -> Dictionary:
    return {"species_id": species_id, "display_name": display_name, "field_notes": field_notes, "difficulty": scan_difficulty, "reward": discovery_reward}
