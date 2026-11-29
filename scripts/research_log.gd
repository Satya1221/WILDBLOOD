extends Node
class_name ResearchLog
signal species_recorded(species_id: String)
var records: Dictionary = {}
func record_species(species_id: String, observation: Dictionary = {}) -> void:
    if species_id.strip_edges().is_empty(): return
    var entry: Dictionary = records.get(species_id, {"observations": 0, "data": []})
    entry["observations"] = int(entry.get("observations", 0)) + 1
    var data: Array = entry.get("data", [])
    data.append(observation.duplicate(true))
    entry["data"] = data
    records[species_id] = entry
    species_recorded.emit(species_id)
func is_recorded(species_id: String) -> bool:
    return records.has(species_id)
