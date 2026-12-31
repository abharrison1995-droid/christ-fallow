extends SceneTree
const Owner = preload("res://scripts/entities/wildlife_contact.gd")
const Selection = preload("res://scripts/entities/wildlife_contact_selection.gd")

func _initialize() -> void:
	var explicit: Dictionary = {"--wildlife-contact":Owner.TYPES,"--wildlife-contact-pilot2":Owner.PILOT2_TYPES}
	explicit.merge(Owner.ROLLOUT_BATCHES)
	var all_species: Dictionary = Owner.DEFAULT_TYPES.duplicate()
	for table: Dictionary in explicit.values():
		all_species.merge(table)
	all_species["unknown/irrelevant"] = "NONE"
	var matrix: Array = [[], ["--unrelated"], [Owner.LEGACY_FLAG]]
	for key: String in explicit:
		matrix.append([key])
		matrix.append([Owner.LEGACY_FLAG,key])
	var flags: Array = explicit.keys()
	matrix.append(flags)
	matrix.append(flags+[Owner.LEGACY_FLAG])
	var checks:=0
	var failures:=0
	for options: Array in matrix:
		var chosen: Dictionary=Owner.DEFAULT_TYPES
		if not options.is_empty():
			var scoped := {}
			var isolation:=false
			for key: String in explicit:
				if key in options:
					isolation=true
					scoped.merge(explicit[key])
			if isolation:
				chosen=scoped
		if Owner.LEGACY_FLAG in options:
			chosen={}
		for species: String in all_species:
			for type: String in [all_species[species],"INVALID"]:
				var expected: bool=chosen.has(species) and chosen[species]==type
				var actual:=Selection.enabled(species,type,PackedStringArray(options),
					Owner.DEFAULT_TYPES,Owner.TYPES,Owner.PILOT2_TYPES,Owner.ROLLOUT_BATCHES,Owner.LEGACY_FLAG)
				checks+=1
				if actual!=expected:
					failures+=1
					push_error("FAIL "+species+" "+type+" "+str(options))
	print("SELECTION POLICY checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
