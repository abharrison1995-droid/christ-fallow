# In-game text legibility and floating interact prompt

> Tickets U0–U2, Job 7b. Added 8 Dec 2026 to run right after Cavern Phase 4 (Job 7) and before Wild Bands core (Job 8). Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> **Status (10 Dec 2026):** Implemented (U0–U2), uncommitted, awaiting owner visual approval ([review](../reviews/JOB_7B_TEXT_AND_PROMPTS_REVIEW.md)). `verify_world_prompts.gd` passes 63 checks.
>
> Code references name the file and symbol at `333b115`.

## What exists and why it looks grainy

Right now world-anchored labels and prompts live across 15 `Label3D.new()` sites (`human_unit_visuals.gd`, `wildlife_husbandry.gd`, `player_interaction.gd`, `world_generator.gd`, `world_sites.gd`, `opening_cavern.gd`, `cave_expedition.gd`, `tutorial_beacon.gd`, `combat_vfx.gd`, `combat_command_system.gd`).

- Each `Label3D` renders inside 3D world space at small glyph sizes (`font_size` 21–32), shrinks with perspective, lacks uniform outlines/contrast (wildlife labels have no outline), and passes through the **PSX/pixel post-process shader**. That turns distant names into shimmering, grainy pixels until the player walks right up.
- Several prompts still hardcode `"[E] ..."` (`human_unit_visuals.gd` `_refresh_negotiation_prompt()`, `wildlife_husbandry.gd` `_refresh_interaction_label()`) instead of reading `Preferences.keybind_text("interact")`, and multiple world objects can show competing `[E]` text at once.

## Locked requirements (owner, 8 Dec 2026)

1. **Crisp screen-space nameplates:** render persistent world-anchored nameplates and labels on a 2D `CanvasLayer` **above** the 3D/PSX pixel filter pass, projected from 3D world anchors via `Camera3D.unproject_position()`. Text stays razor-sharp at medium and far range, scales cleanly across `1280×720`, `1600×900`, `1920×810` and `90%`/`110%` UI scale, and fades smoothly with distance instead of pixelating.
2. **Tiered nameplate visibility:**
   - **Leaders, bosses, and key landmarks/sites** stay readable from farther out.
   - **Regular tribesmen and wild animals** show crisp names only within a closer look/proximity radius so busy settlements stay uncluttered.
3. **Floating Interact keycap + tiny verb:** replace all `"Press E"` / `"[E] ..."` world strings with a unified floating keycap displaying the live `Preferences.keybind_text("interact")` binding:
   - **Approach range (outer radius):** subtle/dimmed keycap outline showing the target is interactable ahead without visual clutter.
   - **Interact range (inner radius):** the keycap **fills / lights up** (warm Fallow gold/amber fill and glow) and displays a **tiny 1–2 word verb** (e.g. `Gather`, `Mount`, `Talk`, `Loot`, `Enter`, `Craft`, `Tame`, `Negotiate`, `Offer Food`, `Feed`) — illuminating **only the single active target** that pressing Interact will trigger (matching `player_interaction.gd` and active-interior priority).
4. **Compatibility:** works in both third-person and first-person views, in the overworld and inside both cave interiors (`Hollow Jaw` and `Waking Hollow`), respects `blocks_world_input()` (hidden behind fullscreen drawers/modals), and updates immediately when `Preferences` keybinds or UI scale change.

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes: **S** scripted Forward+ verifier, **R** rendered capture or playtest, **O** owner approval.

**U0 — World label and prompt overlay (`scripts/ui/world_prompts_overlay.gd` (new)).**
- **Overlay:** a `CanvasLayer` mounted with the HUD (above the 3D viewport and PSX shader, below fullscreen modals) projecting registered 3D anchors through the active `Camera3D`.
- **Styling:** `FallowTheme` typography, crisp contrast outline/backdrop, clamped viewport bounds where needed, hidden behind the camera (`Camera3D.is_position_behind()`), and smooth alpha falloff at outer distance.
- **Two-stage keycap widget:** renders the live Interact key (`Preferences.keybind_text("interact")`) in an approach (dim/hollow) state and an in-range active (filled/glowing + tiny 1–2 word verb) state.
- **Save risk:** none.
- **Acceptance:** S (in U2) and R captures at `90%` and `110%` UI scale.

**U1 — Migrate legacy `Label3D` prompts and unify active target priority.**
- **Files:** `player_interaction.gd`, `human_unit_visuals.gd`, `wildlife_husbandry.gd`, `world_generator.gd`, `world_sites.gd`, `opening_cavern.gd`, `cave_expedition.gd`, `tutorial_beacon.gd`, `hud_controller.gd`, `hud_panels.gd`.
- **Single target authority:** expose a clean query in `player_interaction.gd` (and active interior) returning the exact target + verb that `try_interact_or_harvest()` will trigger, so the illuminated keycap always matches what pressing Interact actually executes.
- **Migration:** move persistent unit/leader/wildlife nameplates, weapon bench, deposits, shrines, cave mouths, and Waking Hollow / Hollow Jaw prompts onto the crisp 2D overlay; remove hardcoded `[E]` strings in `human_unit_visuals.gd` and `wildlife_husbandry.gd`. Keep short-lived floating combat popups (`combat_vfx.gd`) crisp or out of scope unless needed for legibility.
- **Tiered ranges:** keep leaders, bosses, and cave/landmark anchors visible at extended range; gate regular villager and wild-animal nameplates to closer look/proximity range.
- **Save risk:** none.
- **Acceptance:** S (in U2) and R captures in overworld settlement, gather site, mount, and Waking Hollow / Hollow Jaw in both first-person and third-person views.

**U2 — `verify_world_prompts.gd` (new).**
- **Cases it covers:**
  - Projected overlay stays crisp above the 3D pass, hides behind camera, and hides when fullscreen drawers/modals block world input.
  - Tiered visibility: leader/boss nameplate visible farther than regular villager/animal nameplate.
  - Floating keycap switches from dimmed approach state to filled/lit + tiny verb inside interact range, on **only one** active target even when multiple interactables overlap.
  - Active target + verb matches the actual result of pressing Interact (hand gather, feral offer, mount/tame, weapon bench, cave entry/loot).
  - Live keybind rebind in `Preferences` updates the keycap letter immediately (zero hardcoded `[E]`).
  - Works in third-person, first-person, and inside both cave interiors at `90%` and `110%` UI scale (`1280×720` and `1600×900`).
- **Regressions:** `verify_campaign_ui` (default and `--large-ui`), `verify_first_person_pov`, `verify_opening_cavern`, `verify_cave_expedition`, `verify_player_gathering`, `verify_living_tribe`.
- **Acceptance:** S, R captures, and O sign-off at playtest.
