# B4 · Campaign cinematics and tutorial cards

Review branch `little-steve/b4-cinematics` starts at OR9 `f3439aba23666067250afb98ee372f15d541f2c1`. Only the first-camp challenge and the seated survivor speech use the new shot list. Keep the branch local for Alex and Big Steve. B0 and B1 compatibility is unverified.

## Author a scene

A player is a Node3D in the live campaign. Mount it under the scene that owns its lifetime. Supply the current player actor and a nonempty ordered list. The owner decides when to start, what counts as complete and what to save.

```gdscript
const Cinematic = preload("res://scripts/systems/cinematic_player.gd")

func introduce_guide(leader: Node3D, guide: Node3D, marker: Label3D) -> void:
	var film := Cinematic.new()
	add_child(film)
	var shots := [
		{"target": guide, "seconds": 2.0, "height": 1.35,
			"offset": Vector3(0.4, 0.1, 2.1), "end_fov": 43.0,
			"fade_in": 0.2, "speaker": "Kou-ugh", "line": "I hear something."},
		{"target": guide, "seconds": 2.4, "height": 1.4,
			"offset": Vector3(-0.35, 0.0, 1.8), "fade_out": 0.25,
			"speaker": "Kou-ugh", "line": "By the exit."},
	]
	film.completed.connect(film.queue_free, CONNECT_ONE_SHOT)
	if not film.play(leader, shots, [marker]):
		remove_child(film)
		film.queue_free()
```

The example reuses the exit lines for illustration. It is not wired to the rescue. Use tabs in project scripts. The two actual configurations are in [HollowStory](../../scripts/systems/hollow_story.gd). A persistent owner may reuse the same player. Call `restore()` to cancel without firing completion. On a one-use instance, release the node after cancellation too.

- Each shot begins at the previous shot’s end. A new target or offset cuts immediately. Height and camera offset are world metres relative to the target and focus respectively. Keep the offset away from the vertical look axis. Optional `end_offset` and `end_fov` ease over the shot from `offset` and `fov` (48° default).
- `fade_in` and `fade_out` are seconds from and to black. Pair them across a cut. `tint` is a Color and `shake` is camera offset in metres. Both decay over the first 0.42 s. Reduced motion keeps the first framing of each shot and omits fades, tint, shake and caption animation.
- Use a live tribesman rig for `action`. The player advances its presentation animation with zero locomotion. Match the clip to the pose. RELAX_TALK sits down. The pilot uses IDLE for the standing chief. Gameplay owns repositioning, physical state and any encounter-specific pose reset.
- Provide `speaker` separately from `line`. Body newlines wrap normally. Legacy lines retain the original first-newline speaker convention. The brass speaker plate refreshes even when both people say the same words.
- Use `music` for an existing campaign state and `sfx` for an existing SoundManager cue, with optional `db`. Audio changes once per cut. The challenge uses COMBAT and a quiet stun_daze on the last line. The survivor inherits the campaign score. No audio asset, title state, soundtrack pool or swing sound was added. Restoration requests the previous music state only while the cue still owns it. SoundManager can select a different track in that pool. There is no sample-accurate rewind.
- Keep the gameplay consequence in the owner. The framework never grants XP, touches inventories or serializes actors. Normal end and Skip share one completion path. Cancellation, loss of target or camera and tree exit release ownership without advancing the encounter.

## Author a tutorial

```gdscript
var card = GameState.hud_controller.open_dialogue({
	"lesson": "example", "clip": "travel",
	"card": ["Travel", "Practise beside the fire.",
		[["jump", "Jump", "Clear a small obstacle."]]],
})
```

Use the existing HUD dialogue path. Supply a title, short introduction and rows of binding ID, action and instruction. Use the basename of a matched muted demonstration and still in `assets/tutorial`. Without a video the text and Continue remain usable. The original OR9 lesson IDs continue to work. A card uses manual pause and leaves the UI clock running. Enter activates focus, Tab and arrows move focus, Escape or pad B dismisses. Controller accept uses Godot UI focus. A reduced-motion card waits on the still for Play or Replay. Binding labels follow Preferences changes. The movement label represents the fixed WASD movement keys. Follow and Hold use the existing order-key composer.

## Audit and rollout

1. **Pilots.** FirstLiberation keeps `meeting → lesson → hostile`. Only dismissal permits a raid. LiberatedCamp keeps the saved survivor pending flag. Continue restarts an interrupted film at its first shot or reopens the pending lesson. It never needs a second reward path. A completed speech stays complete. Frame-accurate seek is outside v5.
2. **Review gate.** Review the two clips and both roster paths before additional migrations. Compare B0/B1 changes around HollowStory, HUD dialogue, Preferences, audio state and save teardown. Do not apply the OR9 route twice. No merge, push or global conversion is included.
3. **Low-risk next steps.** The warning still manually places Kou-ugh and previews moving workers. The exit listener still owns a light and rescue-stage transition. Migrate one at a time with matching skip, load and companion checks. Keep their world side effects in the current owners.
4. **Opening and den.** The run-in stages temporary bodies, lava, terrain warmup and a cave handoff. Awakening interleaves player names with legacy split captions. Ash Horn uses a phase-specific pause button, physical pose suspension, an engagement cue, health reveal and a separate rise. Preserve these hooks, exact dialogue and boss music timing before changing any shot. Recheck the title flow and both phase saves.
5. **Later scenes.** Arena intro, raid parley and festival have their own camera and exit rules. Review audience, decision prompts and reward boundaries individually. None uses the pilot tracks.

**Sound gaps.** No approved line-specific performances for the possessed challenge or survivor promise were identified. The awakening collapse, magma reveal and guide reactions would need owner-selected sync cues before a later migration. No voice substitution, new recording or replacement of the approved score. No swing cues.

**Limits.** Shots use authored offsets without automatic terrain obstruction correction. Review additional seeds and unusually tall outfits. The film player expects a live campaign HUD, controller and skinned leader. Keep card copy short enough for the existing modal. Physical controller feel, speaker listening quality and combined B0/B1 behavior need owner review.

## Verification on Windows · 30 December 2026

Implementation and verifier commit `5b55c6742621ab50e344143db84f4743eea82fd4`. The final documentation commit adds this report and the file router. Runner logs identify the pre-commit working tree on f3439aba. Tests used Godot 4.8 Forward+ on the local AMD Radeon, isolated application data and a 60 Hz fixed clock. Results require exit 0, the explicit pass marker and no FAIL, SCRIPT ERROR or Parse Error in console or stderr.

| Case | Flow | Result |
|---|---|---|
| b4bake | Approved Crown Ridges heightfield for the runner's missing tile directory | 16 tiles with verified edges |
| b4before | OR9 gameplay with a capture-only subclass of verify_first_liberation | 184 passed |
| b4pilot | Scratch replay of both saves after converting only the challenge | 8 passed. Visual review caught seated animation on the standing chief. Corrected before b4after |
| b4after | Creator, gear, staged boss phases, healer, first fire, warning, approach, cold Continue in challenge, lesson and survivor speech, live J rebind, Replay, pause, Enter, hostility, succession, staged deaths, reward and rebuilding reloads | 194 passed |
| b4controls | Standalone player at 640×360 and UI 0.9, 1.0 and 1.1. Click, bound Pause and synthetic controller B, Tab and Enter on a custom card, movement lock, identical multiline captions with changing speakers, reduced motion, active music gain and outgoing stop, unload during prior manual pause | 61 passed |
| b4normal | Alternate roster flag, reduced-motion challenge and still, explicit Play, Esc skips, click Continue, protected last worker, one survivor, rebuilding and reload | 202 passed |

```powershell
$project = "C:\Users\Typhoon v1\Desktop\christ-fallow-b4"
$runner = "$env:TEMP\cfo10w30\run-case.ps1"
$base = @{ Project = $project; QuitFrames = 60000; GodotExtra = @("--resolution","960x540") }
& $runner @base -Id b4bake -Script res://scripts/tools/bake_overhaul_heightfield.gd -CaseArgs @("--out-dir=$env:TEMP/cf-o4b-tiles")
# b4before used the capture-only version of verify_b4.gd on OR9.
& $runner @base -Id b4before -Script res://scripts/tools/verify_b4.gd -CaseArgs @("--b4-movie")
& $runner @base -Id b4pilot -Script res://b4_test.gd
$base.SeedCachesFrom = "$env:TEMP\cfo10w30\b4before"
& $runner @base -Id b4after -Script res://scripts/tools/verify_b4.gd -CaseArgs @("--b4-movie")
$base.GodotExtra = @("--resolution","640x360")
& $runner @base -Id b4controls -Script res://scripts/tools/verify_b4_controls.gd
$base.GodotExtra = @("--resolution","960x540")
& $runner @base -Id b4normal -Script res://scripts/tools/verify_b4.gd -CaseArgs @("--normal-roster")
```

Use fresh IDs on replay. SeedCachesFrom only copies shader and Vulkan caches. Omit it on a different machine. The baseline and intermediate probes stay in scratch. For the final branch use the last three cases. The external review directory holds four silent 960×540 H.264 viewport captures at 30 fps, 162 frames per challenge and 375 per speech. Both runs used the same route and camera beats in separately generated worlds. The verifiers stage travel, damage and outcomes. These clips do not establish an earned campaign clear.

**Baseline and diagnostics.** [OR9's own report](OR9_ROAD.md) records the broad legacy verify_opening_cavern failure on both OR8 and OR9 (72 of 308, exit 1, null follower in _captive_pen after lion and attack failures), and an unrelated valley projectile shield assertion. These were not rerun or fixed here. The B4 subclasses inherit the opening suite's pass marker. Their counts refer only to their own flows. The initial b4import bootstrap combined editor import with a game script, which logged missing autoloads. It is excluded from verification. Import completed and the separate runtime cases used the actual title and campaign autoloads.
