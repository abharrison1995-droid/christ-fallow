extends RefCounted
## Fields & Herds, Outposts, and live workforce job descriptions.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const PenReview=preload("res://scripts/core/modular_pen_review.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const Upkeep = preload("res://scripts/core/colony_upkeep.gd")
const Forecast=preload("res://scripts/core/food_forecast_review.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const WorkerAI = preload("res://scripts/entities/unit_ai_routines.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const CROP_ACTIONS := ["Sowing", "Tending", "Harvesting"]
const CROP_APPROACHES := ["Going to sow", "Going to tend", "Going to harvest"]
const CROP_READY := ["Ready to sow", "Ready to tend", "Ready to harvest"]
const CROP_WAITS := {
	Farming.CropWait.NO_FIELD: "No completed Crop Fields",
	Farming.CropWait.OUT_OF_RANGE: "Crop Fields out of range",
	Farming.CropWait.GROWING: "Waiting for crops to grow",
	Farming.CropWait.CLAIMED: "Nearby field jobs claimed",
	Farming.CropWait.BLOCKED: "Field approach blocked",
}
const WORK_ACTIVITIES := {
	WorkerAI.WorkActivity.BUILD: "Building",
	WorkerAI.WorkActivity.CRAFT: "Crafting",
	WorkerAI.WorkActivity.HUNT: "Hunting",
	WorkerAI.WorkActivity.FISH: "Fishing at River Fish Weir",
	WorkerAI.WorkActivity.RESCUE: "Rescuing a wounded ally",
	WorkerAI.WorkActivity.PRAY: "Praying",
	WorkerAI.WorkActivity.TRAIN: "Drilling at the Training Hall",
	WorkerAI.WorkActivity.NO_GATHER_TARGET: "Idle · No gathering target nearby",
	WorkerAI.WorkActivity.NO_BARRACKS: "Idle · No completed Training Hall",
	WorkerAI.WorkActivity.THREAT: "Responding to danger",
}
const GATHER_ACTIVITIES := {
	"BERRY_BUSH": "Foraging berries", "TREE": "Gathering Wood",
	"FLINT": "Gathering Flint", "STONE": "Gathering Stone",
}


static func _populate_outposts_card(drawer: VBoxContainer) -> void:
	var outposts: Array = GameState.get_faction_buildings(0, "OUTPOST", false)
	if outposts.is_empty():
		var empty_card: PanelContainer = drawer._card(drawer)
		var lock_reason: String = GameState.get_building_lock_reason(0, "OUTPOST")
		var msg := "No Outposts built yet. Build one at an authored regional outpost site via [B] Build -> Settlement."
		if not lock_reason.is_empty():
			msg = "Outposts unlock at Tribal Level 5 (%s). Place one on an authored regional outpost site." % lock_reason
		var info_lbl := Look.label(msg, &"QuietLabel")
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_card.add_child(info_lbl)
		return

	var available := []
	for u in GameState.get_faction_units(0, true):
		if u.is_leader or u.is_child or u.role == GameData.Role.WARRIOR or u.role == GameData.Role.TRAINEE:
			continue
		if u.get("is_wounded") == true or u.get("is_arena_combatant") == true:
			continue
		if u.has_method("is_out_of_commission") and u.is_out_of_commission():
			continue
		if str(u.get("assigned_outpost_id")).is_empty() and u.get("_porter_returning") != true:
			available.append(u)

	for outpost in outposts:
		var site_id: String = str(outpost.get("outpost_site_id"))
		var site := OutpostRules.site_by_id(GameState.valley_layout, site_id)
		var res_key := OutpostRules.site_resource(site)
		var card: PanelContainer = drawer._card(drawer, Look.GOLD if outpost.is_constructed else Look.EDGE)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var title_txt := OutpostRules.site_label(site)
		if not outpost.is_constructed:
			title_txt += " (Blueprint)"
		vb.add_child(Look.label(title_txt, &"SectionTitle", 18))

		var stored_parts := PackedStringArray()
		var storage: Dictionary = outpost.outpost_storage
		for rk: String in storage:
			var amt := float(storage[rk])
			if amt > 0.0:
				stored_parts.append("%.0f %s" % [amt, GameData.resource_label(rk)])
		var stored_txt := ", ".join(stored_parts) if not stored_parts.is_empty() else "Empty"
		var status_lbl := Look.label(
			"Yield: %s  ·  Stored: %.0f / %.0f (%s)" % [
				GameData.resource_label(res_key) if not res_key.is_empty() else "Regional",
				OutpostRules.total_stored(storage),
				GameData.OUTPOST_STORAGE_CAPACITY,
				stored_txt,
			],
			&"QuietLabel",
			14
		)
		status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(status_lbl)

		var workers := OutpostRules.get_outpost_workers(GameState, 0, site_id)
		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 10)
		vb.add_child(hdr)
		var w_lbl := Look.label("Stationed Workers: %d / %d" % [workers.size(), GameData.OUTPOST_MAX_WORKERS], &"QuietLabel", 14)
		w_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(w_lbl)
		var assign_btn := Look.button("Assign Worker", func():
			if available.is_empty():
				return
			var pick: Node = available[0]
			if OutpostRules.assign_worker_to_outpost(GameState, pick, outpost):
				drawer.refresh()
		)
		assign_btn.disabled = available.is_empty() or workers.size() >= GameData.OUTPOST_MAX_WORKERS
		drawer.tag(assign_btn, "outpost-assign:" + site_id)
		hdr.add_child(assign_btn)

		for w in workers:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			vb.add_child(row)
			var w_name := str(w.get("unit_name"))
			if w.get("_porter_returning") == true:
				w_name += " (Carrying goods home)"
			var nl := Look.label(w_name, &"QuietLabel", 13)
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(nl)
			var rec_btn := Look.button("Recall", func():
				OutpostRules.recall_worker_from_outpost(w)
				drawer.refresh()
			)
			drawer.tag(rec_btn, "outpost-recall:%d" % int(w.get("unit_id")))
			row.add_child(rec_btn)


static func _populate_farms(drawer: VBoxContainer) -> void:
	var card: PanelContainer = drawer._card(drawer)
	var stack := VBoxContainer.new()
	card.add_child(stack)
	drawer._farm_label = Look.label("")
	drawer._farm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(drawer._farm_label)
	var harvest := Button.new()
	harvest.text = "Harvest surplus livestock"
	harvest.pressed.connect(func():
		harvest.release_focus()
		_harvest_livestock(drawer)
	)
	drawer.tag(harvest, "harvest-livestock")
	stack.add_child(harvest)
	drawer._mount_rows = VBoxContainer.new()
	stack.add_child(drawer._mount_rows)
	_update_farm_status(drawer)


static func _update_farm_status(drawer: VBoxContainer) -> void:
	var lines := PackedStringArray()
	if Forecast.enabled():lines.append(Forecast.summary(GameState,0))
	var fields := GameState.get_faction_buildings(0, "CROP_FIELD", true)
	var blocked_fields := {}
	for unit in GameState.get_faction_units(0):
		if unit._crop_retry_remaining > 0.0 and is_instance_valid(unit._crop_blocked_field):
			blocked_fields[unit._crop_blocked_field] = true
	for i in range(fields.size()):
		var field: Node = fields[i]
		var status: String = ["Fallow", "Growing · %d%%" % roundi(field.crop_progress / Farming.CROP_GROW_TIME * 100.0), "Ripe"][field.crop_stage]
		var worker: Node = field.get_crop_worker()
		var job := ""
		if worker != null:
			job = "  ·  %s · %s" % [worker.unit_name, _crop_action(field, worker)]
		elif blocked_fields.has(field):
			job = "  ·  Approach blocked"
		elif field.crop_needs_work():
			job = "  ·  %s" % CROP_READY[field.crop_stage]
		lines.append("Crop Field %d  ·  %s%s" % [i + 1, status, job])
	var pens := GameState.get_faction_buildings(0, "ANIMAL_PEN", true)
	for i in range(pens.size()):
		var pen_cap:int=PenReview.capacity(pens[i],0)
		var herd: Array = pens[i].get_herd()
		var trained := 0
		for animal in herd:
			if animal.is_trained_mount(0):
				trained += 1
		lines.append("Animal Pen %d  ·  %d/%d animals  ·  %d trained mounts" % [i + 1, herd.size(), pen_cap, trained])
		if Forecast.enabled():lines.append("  "+Forecast.pen_summary(GameState,pens[i]))
	var roosts := GameState.get_faction_buildings(0, "SKY_ROOST", true)
	for i in range(roosts.size()):
		var flyers: Array = roosts[i].get_herd()
		var trained := flyers.filter(func(animal: Node) -> bool: return animal.is_trained_mount(0)).size()
		lines.append("Sky Roost %d  ·  %d/%d flyers  ·  %d trained mounts" % [i + 1, flyers.size(), Farming.ROOST_CAPACITY, trained])
		if Forecast.enabled():lines.append("  "+Forecast.pen_summary(GameState,roosts[i]))
	var mounts := Upkeep.trained_mounts(GameState, 0)
	if not mounts.is_empty() and not Forecast.enabled():
		lines.append("Mount rations · %.0f Food at midnight" % Upkeep.mount_food_required(mounts))
	drawer._farm_label.text = "\n".join(lines) if not lines.is_empty() else "Build a Crop Field or Animal Pen in [B] Build."
	_update_mount_rows(drawer, mounts.filter(func(animal: Variant) -> bool: return animal is Node))


const SaddleReview = preload("res://scripts/core/deer_saddle_review.gd")

const SCOUT_STATES := {"outbound": "Flying out", "circling": "Circling", "resting": "Resting", "returning": "Flying home"}


static func _update_mount_rows(drawer: VBoxContainer, mounts: Array) -> void:
	var signature := []
	var choices := {}
	var units := GameState.get_faction_units(0)
	var bench:Node3D=GameState.nearby_weapon_bench(GameState.commander(1))
	var pens:Array=GameState.get_faction_buildings(0,"ANIMAL_PEN",true).filter(func(p):return PenReview.applies(p))
	for pen in pens:
		signature.append([pen.get_instance_id(),pen.pen_review_columns,pen.pen_review_rows,pen.pen_review_gate_open,PenReview.gate_refusal(GameState,pen)])
	for species in ["DEER", "BOAR"]:
		if SaddleReview.enabled(species):
			signature.append([species,SaddleReview.stock(GameState,species),SaddleReview.order_refusal(GameState,bench,species)])
	for animal in mounts:
		var eligible: Array[Node] = []
		if GroundRiding.can_offer_bond(animal):
			for rider in units:
				if rider.bonded_mount_id == 0 and GroundRiding.available(rider) and GroundRiding.eligible(rider, animal):
					if not SaddleReview.applies(animal) or SaddleReview.bond_refusal(GameState,animal,rider).is_empty():
						eligible.append(rider)
		choices[animal.livestock_id] = eligible
		signature.append([animal.livestock_id, animal.bonded_rider_id, eligible.map(func(u: Node) -> int: return u.unit_id),SaddleReview.fitted(animal),SaddleReview.bond_refusal(GameState,animal) if SaddleReview.applies(animal) else "",SaddleReview.return_refusal(GameState,animal) if SaddleReview.applies(animal) and SaddleReview.fitted(animal) else ""])
	var rows: VBoxContainer = drawer._mount_rows
	if signature != drawer._mount_signature and not drawer._has_open_popup():
		drawer._mount_signature = signature
		for child in rows.get_children():
			rows.remove_child(child)
			child.queue_free()
		for pen in pens:
			_add_pen_controls(drawer,rows,pen)
		for species in ["DEER", "BOAR"]:
			if SaddleReview.enabled(species):
				_add_saddle_order(drawer,rows,bench,species)
		for animal in mounts:
			_add_mount_row(drawer, rows, animal, choices[animal.livestock_id])
	for row in rows.get_children():
		if not row.has_meta("animal"):
			continue
		var animal: Node = row.get_meta("animal")
		if not is_instance_valid(animal):
			continue
		var label := row.get_node("MountStatus") as Label
		var rider: Node = animal._bonded_rider
		label.text = animal.animal_name
		if SaddleReview.applies(animal):
			label.text+=" | Fitted %s saddle" % animal.animal_type.to_lower() if SaddleReview.fitted(animal) else " | No fitted saddle"
			if not is_instance_valid(rider):
				var reason:String=SaddleReview.bond_refusal(GameState,animal)
				if reason.is_empty() and choices.get(animal.livestock_id,[]).is_empty():
					reason="No eligible nearby rider."
				if not reason.is_empty():
					label.text+="\n"+reason
		if is_instance_valid(rider):
			var percent := floori(100.0 * rider.riding_drill / Farming.RIDING_DRILL_TIME)
			var state := "%s drill %d%%" % ["Roost" if animal.flight != null else "Riding", percent]
			if not rider.scout_task.is_empty():
				state = SCOUT_STATES[rider.scout_task["phase"]]
			elif animal.flight != null and percent >= 100:
				state = "Ready to scout"
			label.text += " · %s · %s" % [rider.unit_name, state]
		elif Farming.bond_cap(animal.animal_type) == 0:
			label.text += " · Chieftain"
		if animal.missed_rations >= Farming.MISSED_RATION_LIMIT:
			label.text += " · Needs a feeding at its %s" % ("Roost" if animal.flight != null else "pen")
		elif animal.missed_rations > 0:
			label.text += " · Missed a midnight ration"


static func _add_mount_row(drawer: VBoxContainer, rows: VBoxContainer, animal: Node, eligible: Array[Node]) -> void:
	var row := VBoxContainer.new()
	row.set_meta("animal", animal)
	rows.add_child(row)
	var label := Look.label("")
	label.name = "MountStatus"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)
	if animal.bonded_rider_id > 0:
		var release := Button.new()
		release.text = "Release Rider"
		drawer.tag(release, "release-rider:%d" % animal.livestock_id)
		release.pressed.connect(func():
			if GameState.release_player_rider(animal):
				_update_farm_status(drawer))
		row.add_child(release)
	elif Farming.bond_cap(animal.animal_type) != 0:
		var picker := OptionButton.new()
		picker.fit_to_longest_item = false
		picker.add_item("Assign Rider")
		picker.set_item_disabled(0, true)
		for rider in eligible:
			picker.add_item(rider.unit_name)
		picker.disabled = eligible.is_empty()
		drawer.tag(picker, "assign-rider:%d" % animal.livestock_id)
		picker.item_selected.connect(func(index: int):
			if index > 0 and index <= eligible.size() and GameState.assign_player_rider(animal, eligible[index - 1]):
				_update_farm_status(drawer)
			else:
				picker.select(0))
		row.add_child(picker)
	if SaddleReview.applies(animal) and SaddleReview.fitted(animal) and animal.bonded_rider_id==0 and animal.rider_unit_id==0:
		var returned:=Button.new()
		returned.text="Return fitted saddle"
		var reason:String=SaddleReview.return_refusal(GameState,animal)
		returned.disabled=not reason.is_empty()
		returned.tooltip_text=reason
		drawer.tag(returned,"return-saddle:%d"%animal.livestock_id)
		returned.pressed.connect(func():
			if SaddleReview.return_saddle(GameState,animal):
				_update_farm_status(drawer))
		row.add_child(returned)


static func _add_pen_controls(drawer:VBoxContainer,rows:VBoxContainer,pen:Node3D)->void:
	var row:=VBoxContainer.new()
	rows.add_child(row)
	var size:=PenReview.half_for(pen)*2.0
	var label:=Look.label("Pen %dm × %dm • %d/%d livestock"%[int(size.x),int(size.y),pen.get_herd().size(),PenReview.capacity(pen,0)],&"QuietLabel",14)
	row.add_child(label)
	var gate:=Button.new()
	gate.text="Close gate" if pen.pen_review_gate_open else "Open gate"
	var why:String=PenReview.gate_refusal(GameState,pen)
	gate.disabled=not why.is_empty();gate.tooltip_text=why
	drawer.tag(gate,"pen-gate:%d"%pen.get_instance_id())
	gate.pressed.connect(func():
		if PenReview.toggle_gate(GameState,pen):_update_farm_status(drawer))
	row.add_child(gate)
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		if not why.is_empty():
			var gate_reason:=Look.label(why,&"QuietLabel",14)
			gate_reason.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			row.add_child(gate_reason)
		var review_columns:=HBoxContainer.new()
		review_columns.add_theme_constant_override("separation",18)
		row.add_child(review_columns)
		for axis in ["width","length"]:
			var axis_card:=VBoxContainer.new()
			axis_card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			review_columns.add_child(axis_card)
			_add_pen_expansion_review(drawer,axis_card,pen,axis)
		return
	var grow:=HBoxContainer.new();row.add_child(grow)
	for axis in ["width","length"]:
		var btn:=Button.new();btn.text="Expand %s"%axis
		btn.tooltip_text="Review cost: 10 Wood + 2 Stone; terrain, building and actor clearance required."
		btn.disabled=not PenReview.local_refusal(GameState,pen).is_empty() or (pen.pen_review_columns>=2 if axis=="width" else pen.pen_review_rows>=2)
		drawer.tag(btn,"pen-expand-%s:%d"%[axis,pen.get_instance_id()])
		btn.pressed.connect(func():
			if PenReview.expand(GameState,pen,axis):_update_farm_status(drawer))
		grow.add_child(btn)


# Explicit preview performs the expensive footprint check only on request.
# Confirmation always re-reads the native authority; preview never debits resources.
static func _add_pen_expansion_review(drawer:VBoxContainer,row:VBoxContainer,pen:Node3D,axis:String)->void:
	var caption:=axis.capitalize()
	var columns:int=pen.pen_review_columns+(1 if axis=="width" else 0)
	var rows:int=pen.pen_review_rows+(1 if axis=="length" else 0)
	var maxed:=columns>2 or rows>2
	var next_size:=PenReview.half_size(columns,rows)*2.0
	var quote: String = "%s: %dm x %dm | %d livestock | 10 Wood + 2 Stone" % [caption,int(next_size.x),int(next_size.y),PenReview.capacity(pen,0)+3] if not maxed else "%s: maximum size" % caption
	var summary:=Look.label(quote,&"QuietLabel",14)
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	row.add_child(summary)
	var status:=Look.label("Maximum enclosure reached." if maxed else "Check current clearance before paying.",&"QuietLabel",14)
	status.custom_minimum_size.y=40
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.name="PenPreview"+caption
	row.add_child(status)
	var btn:=Button.new()
	btn.text="Check "+axis
	btn.disabled=maxed
	btn.set_meta("pen_preview_ready",false)
	drawer.tag(btn,"pen-expand-%s:%d"%[axis,pen.get_instance_id()])
	btn.pressed.connect(func():
		if not is_instance_valid(pen):
			return
		var refusal:=PenReview.expansion_refusal(GameState,pen,axis)
		if not refusal.is_empty():
			status.text=refusal
			btn.text="Check "+axis
			btn.set_meta("pen_preview_ready",false)
			return
		if not btn.get_meta("pen_preview_ready",false):
			status.text="Clear at last check. Press Expand to pay."
			btn.text="Expand "+axis
			btn.set_meta("pen_preview_ready",true)
			return
		if PenReview.expand(GameState,pen,axis):
			_update_farm_status(drawer)
		else:
			status.text="Conditions changed. Check again."
			btn.text="Check "+axis
			btn.set_meta("pen_preview_ready",false))
	row.add_child(btn)


static func _add_saddle_order(drawer:VBoxContainer,rows:VBoxContainer,bench:Node3D,species:String="DEER") -> void:
	var row:=VBoxContainer.new()
	rows.add_child(row)
	var label:=Look.label("%s saddles in shared stock: %d | Trial recipe: 3 Hide, 2 Fiber, 2 Wood."%[species.capitalize(),SaddleReview.stock(GameState,species)],&"QuietLabel",14)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)
	var smith=preload("res://scripts/core/smith_order_review.gd")
	if not smith.order(GameState).is_empty() and smith.order(GameState).get("recipe")==SaddleReview.key_for(species):
		var status:=Look.label(smith.status_text(GameState),&"QuietLabel",14)
		status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		row.add_child(status)
	var reason:=SaddleReview.order_refusal(GameState,bench,species)
	var order:=Button.new()
	order.text="Commission %s saddle"%species.to_lower()
	order.disabled=not reason.is_empty()
	order.tooltip_text=reason
	drawer.tag(order,"order-%s-saddle"%species.to_lower())
	order.pressed.connect(func():
		if is_instance_valid(bench) and GameState.faction_controllers[0].queue_craft(SaddleReview.key_for(species),bench):
			_update_farm_status(drawer))
	row.add_child(order)
	if not reason.is_empty():
		var why:=Look.label(reason,&"QuietLabel",14)
		why.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		row.add_child(why)


static func _crop_action(field: Node, worker: Node) -> String:
	var actions := CROP_ACTIONS if worker._is_working_this_frame else CROP_APPROACHES
	return actions[field.crop_stage]


static func _update_workforce_jobs(drawer: VBoxContainer, units: Array) -> void:
	var fields := GameState.get_faction_buildings(0, "CROP_FIELD", true)
	var lines := PackedStringArray()
	for unit in units:
		if unit.is_leader or unit.is_child or unit.role == GameData.Role.WARRIOR:
			continue
		lines.append("%s · %s" % [unit.unit_name, _worker_job(unit, fields)])
	drawer._workforce_jobs_label.text = "\n".join(lines) if not lines.is_empty() else "No adult workers assigned."


static func _worker_job(unit: Node, fields: Array) -> String:
	if unit.is_arena_combatant:
		return "In an Arena bout"
	if unit.is_out_of_commission():
		return "Recovering"
	if unit._is_warhorn_militia():
		return "Serving in the militia"
	if unit._work_activity == WorkerAI.WorkActivity.THREAT:
		return WORK_ACTIVITIES[WorkerAI.WorkActivity.THREAT]
	match GameState.current_phase:
		GameData.SchedulePhase.DUSK_HEARTH:
			return "Dusk meal"
		GameData.SchedulePhase.NIGHT_SLEEP:
			return "Night rest"
	if unit.get("_porter_returning") == true:
		return "Carrying outpost goods home"
	var outpost_id: String = str(unit.get("assigned_outpost_id"))
	if not outpost_id.is_empty():
		var site := OutpostRules.site_by_id(GameState.valley_layout, outpost_id)
		return "Stationed at %s" % OutpostRules.site_label(site)
	if unit._carry_amount > 0.0:
		return "Hauling %s %s" % [str(snappedf(float(unit._carry_amount), 0.01)), String(unit._carry_type).capitalize()]
	var field: Node = unit._crop_field
	var field_index := fields.find(field) if is_instance_valid(field) else -1
	if field_index >= 0 and field.get_crop_worker() == unit:
		return "%s · Crop Field %d" % [_crop_action(field, unit), field_index + 1]
	var activity: String = WORK_ACTIVITIES.get(unit._work_activity, "Idle")
	if unit._work_activity == WorkerAI.WorkActivity.GATHER and is_instance_valid(unit._target_node):
		activity = GATHER_ACTIVITIES.get(unit._target_node.get_meta("node_type", ""), "Gathering")
	elif unit._work_activity == WorkerAI.WorkActivity.FISH and not unit._is_working_this_frame:
		activity = "Heading to River Fish Weir"
	var wait: String = CROP_WAITS.get(unit._crop_wait, "")
	if unit._crop_wait == Farming.CropWait.BLOCKED and is_instance_valid(unit._crop_blocked_field):
		var blocked_index := fields.find(unit._crop_blocked_field)
		if blocked_index >= 0:
			wait = "Crop Field %d approach blocked" % (blocked_index + 1)
	return activity if wait.is_empty() else "%s · %s" % [activity, wait]


static func _harvest_livestock(drawer: VBoxContainer) -> void:
	for pen in GameState.get_faction_buildings(0, "ANIMAL_PEN", true):
		if pen.harvest_surplus_livestock():
			_update_farm_status(drawer)
			return
	GameState.push_log("Keep at least two adults of a species in the pen to breed.", "info")


static func _outpost_signature() -> Array:
	var sig: Array = [GameState.get_building_lock_reason(0, "OUTPOST")]
	for outpost in GameState.get_faction_buildings(0, "OUTPOST", false):
		var site_id: String = str(outpost.get("outpost_site_id"))
		var workers := OutpostRules.get_outpost_workers(GameState, 0, site_id)
		var worker_sig := []
		for w in workers:
			worker_sig.append([int(w.get("unit_id")), w.get("_porter_returning") == true])
		sig.append([site_id, outpost.is_constructed, OutpostRules.total_stored(outpost.outpost_storage), worker_sig])
	return sig
