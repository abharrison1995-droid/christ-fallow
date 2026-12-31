extends RefCounted
## Pure eligibility policy. Data remains owned by WildlifeContact; actor state,
## visual construction, contact, movement, and damage remain with the caller.

static func enabled(species: String, animal_type: String, args: PackedStringArray,
		defaults: Dictionary, first_pilot: Dictionary, second_pilot: Dictionary,
		batches: Dictionary, legacy_flag: String) -> bool:
	if legacy_flag in args:
		return false
	# Explicit pilot flags retain isolated, opt-in-only review semantics.
	var isolated: bool = "--wildlife-contact" in args or "--wildlife-contact-pilot2" in args
	if (first_pilot.get(species, "") == animal_type and "--wildlife-contact" in args) \
			or (second_pilot.get(species, "") == animal_type and "--wildlife-contact-pilot2" in args):
		return true
	for flag in batches:
		if flag in args:
			isolated = true
			if batches[flag].get(species, "") == animal_type:
				return true
	return not isolated and defaults.get(species, "") == animal_type
