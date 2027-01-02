extends "res://scripts/tools/verify_personal_party_review.gd"

var answers:Array[bool]=[]

func _edge(key:Key,down:bool,echo:bool=false)->void:
	var e:=InputEventKey.new();e.keycode=key;e.physical_keycode=key;e.pressed=down;e.echo=echo
	root.push_input(e,true)

func _pad(button:JoyButton,down:bool)->void:
	var e:=InputEventJoypadButton.new();e.button_index=button;e.pressed=down
	root.push_input(e,true)

func _consent(hud:Control)->Control:
	var box:Control=hud.open_dialogue({"lesson":"tainted"})
	box.combat_choice.connect(func(accepted:bool):answers.append(accepted))
	return box

func _exercise()->void:
	for i in 1800:
		await process_frame
		if _state.valley_nav!=null and _state.valley_nav.is_ready() and not _state.is_pipeline_warmup_pending():break
	_state.skip_awakening_guide();_state.bandit_grace_remaining=10000;_state.time_of_day=10.;_state.day_length_seconds=36000
	var hud:Control=_state.hud_controller
	hud.activate_campaign()
	# Actual campaign overlay, intentionally without wiring a staged lesson to raid state.
	var normal:Control=hud.open_dialogue({"lesson":"travel"})
	await process_frame
	_check(is_instance_valid(normal) and _state.is_paused,"Ordinary tutorial pauses actual campaign")
	_edge(KEY_ENTER,true)
	await process_frame
	_check(hud.dialogue()==null,"Ordinary tutorial accepts a fresh press")
	var box:Control=_consent(hud)
	await process_frame
	_check(box.back_button.has_focus() and box.resume.text=="Begin fight" and _state.is_paused,"Consent opens with safe action focused")
	box.resume.grab_focus()
	_edge(KEY_ENTER,true,true);await process_frame
	_edge(KEY_ENTER,false);await process_frame
	_check(answers.is_empty() and hud.dialogue()==box,"Held Accept echo and release crossing actual modal do not start fight")
	# Notification only, not an actual external app switch. Echo never authorises.
	box.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_edge(KEY_ENTER,true,true);await process_frame
	_edge(KEY_ENTER,false);await process_frame
	_check(answers.is_empty(),"Synthetic focus-loss plus stale key cannot give consent")
	# A release without a new click on the new modal cannot commit.
	var release:=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_LEFT;release.position=box.resume.get_global_rect().get_center();release.global_position=release.position;release.pressed=false
	root.push_input(release,true);await process_frame
	_check(answers.is_empty(),"Mouse release over Begin fight without fresh click is inert")
	box.resume.grab_focus();_key(KEY_ENTER);await process_frame
	_check(answers==[true] and hud.dialogue()==null and not _state.is_paused,"One deliberate fresh confirmation only")
	box=_consent(hud);await process_frame
	box.resume.grab_focus();_key(KEY_ESCAPE);await process_frame
	_check(answers==[true,false] and hud.dialogue()==null,"Escape backs away even with Begin fight focused")
	box=_consent(hud);await process_frame
	box.resume.grab_focus();_pad(JOY_BUTTON_B,true);_pad(JOY_BUTTON_B,false);await process_frame
	_check(answers==[true,false,false] and hud.dialogue()==null,"Synthetic pad B backs away, not Begin fight")
	box=_consent(hud);await process_frame
	box.toggle.grab_focus();_key(KEY_ENTER);await process_frame
	_check(answers.size()==3 and hud.dialogue()==box and _state.is_paused,"Video controls cannot confirm combat by Enter")
	await _shot("q8-consent")
	_key(KEY_ESCAPE);await process_frame
	_check(answers==[true,false,false,false] and hud.dialogue()==null,"Back after video leaves one negative choice")
	_check(_state.shrines.active.is_empty(),"No live raid created by isolated modal probe")
