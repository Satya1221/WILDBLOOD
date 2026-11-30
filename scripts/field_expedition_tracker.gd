extends RefCounted
class_name FieldExpeditionTracker

## Lightweight shared utility for expedition clues and confidence scoring.
## Does not own UI or world nodes, keeping it safe to integrate incrementally.

static func clue_quality(age_seconds: float, weather_factor: float = 1.0) -> float:
	var age := maxf(age_seconds, 0.0)
	var weather := clampf(weather_factor, 0.15, 1.0)
	return clampf(exp(-age / 150.0) * weather, 0.0, 1.0)

static func quality_label(value: float) -> String:
	var quality := clampf(value, 0.0, 1.0)
	if quality >= 0.75:
		return "Fresh"
	if quality >= 0.4:
		return "Fading"
	return "Old"

static func clue_summary(species_id: String, quality: float) -> String:
	var species := species_id.replace("_", " ").capitalize()
	return "%s tracks • %s clue" % [species, quality_label(quality)]
