# Job 36: Ochre & Bone review

**15 December 2026.** This is the first review of the Ochre & Bone restyle since `038a19e`, which put the Build v2 menu, the in-game HUD, the drawers and the in-campaign modals on the [ui pack](../SOLO_V1_ROADMAP.md#job-36-p7-ochre--bone-ui) kit. It also closes side job A7's gaps. **Status: approved by the owner on 15 December 2026**, committed on `job36-ochre` (off `overhaul` at `8f7d0d2`) and fast-forwarded into `overhaul`.

## Captures

The contact sheets are in `scratch/job36-review/` in the main checkout:

- `before-ui-<size>-<scale>.png` and `after-ui-<size>-<scale>.png`: the HUD, drawers, inspector, map and modals at 1600×900, 1280×720 and 1920×810, at UI scales 1.0 and 1.1.
- `before-build-menu.png` and `after-build-menu.png`: the Build menu at all three sizes and both scales.
- `a7-before-after.png`: the boss bar, the roll and bow ticks, and the Custom Battle builder and results card.

"Before" is `8f7d0d2` (the main checkout). "After" is the worktree.

## Already in place

The spec's pilot passes on `8f7d0d2` and on the worktree (`verify_build_focus`). B and the Build button both open Build. A short item shows its exact shortage beside a disabled Place, and an affordable one can be placed. Esc and Place both bring the HUD back.

Some A7 items were already done before this pass:

- **POV toggle:** "POV: 3rd Z" sits on the command slab.
- **Custom Battle title entry:** a borderless row on the title.
- **Panel header:** every drawer has the tally, title, subtitle and charcoal rule.

## What changed

- **Boss bar (A7).** The encounter meter was a flat dark box. It now sits on the vitals limestone slab with:
  - a Barlow uppercase name;
  - the phase in umber, turning red ochre during a tell ("Phase 2 · Spear throw");
  - the ochre HP fill with an umber trail;
  - bone notches at the 65% and 30% phase thresholds.

  `verify_boss_mechanics` still reads the same members and passes (63 checks).
- **Roll cooldown (A7).** A 3 px red ochre tick under "[Space] Roll" refills over the 2 s cooldown and hides once the roll is ready. Its row keeps its height when hidden, so the hints never jump.
- **Bow draw (A7).** While the Hunting Bow is drawn, the throw hint becomes "Drawing…", then "Drawing · release LMB" once the pull can loose an arrow, then "Full draw · release LMB". The tick under it fills with the pull and marks the shortest draw. The fill turns sand once that mark is passed. The ticks update every frame, because the HUD's 0.35 s refresh is slower than the 0.46 s draw. `player_controller.gd` is not touched: the HUD only reads `_dash_cd`, `_bow_drawing` and the leader's `bow_draw_ratio`.
- **Custom Battle builder (A7).** The builder was a boxed Cinzel ledger. It now uses the Build drawer's look:
  - the limestone slab with the tally, "CUSTOM BATTLE" and a subtitle;
  - borderless army columns divided by a stone rule;
  - picked units take the sand wash and the red ochre edge;
  - soot secondary buttons and a red ochre Start;
  - recessed fields for the cap and the Chieftain tier.

  Unit names read "Spearman T0" instead of "Spearman T 0". Every member, text and button order the verifier uses is kept.
- **Custom Battle results card (A7).** The results card is on the slab, with the tally, a Barlow verdict, umber column captions and tabular figures. Rematch is the red ochre action and still takes focus.
- **Drawer Close button.** "Close Esc" ran into the hewn ends of the soot slice on every drawer. Its caption now keeps 26 px clear of each end.
- **Verifier.** `capture_ui_inventory.gd` shoots the A7 slices (`a7-boss-roll-bow`, `a7-bow-full-draw`). It checks the tick shares, the bow text through draw and release, the boss bar's slab, phase and notches, and that the bar clears the top strips and the objective.

## Checks

Every case ran through `run-case.ps1` on the worktree, one at a time. Each exited 0, printed its pass marker, and had no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines.

| Case | Result |
| --- | --- |
| `verify_campaign_ui` at 1600×900, 1280×720 and 1920×810, default and `--large-ui` | 6 of 6 pass |
| `capture_ui_inventory` at the three sizes, UI scales 1.0 and 1.1 | 6 of 6, 29 shots each, including the A7 checks |
| `capture_build_menu` at the three sizes and both scales | 15 shots |
| `verify_build_focus` (the spec's pilot) | Pass |
| `verify_world_prompts` | Pass (63 checks) |
| `verify_custom_battles` (title path), default and `--large-ui` | Pass (175 checks each) |
| `verify_opening_cavern` (creator path) | Pass (293 checks) |
| `verify_boss_mechanics` | Pass (63 checks) |

The baseline at `8f7d0d2` ran the same campaign UI, inventory and Build-menu cases: 13 of 13 pass.

## Follow-up pass (owner answers 1, 2 and 5)

**Status: approved by the owner on 15 Dec, with Cinzel dropped.** Committed on `job36-ochre` on top of `37b6d61` and fast-forwarded into `overhaul`.

- **Barlow everywhere.** `FallowTheme.display_font()` now returns Barlow Semi Condensed Bold. Every title, section heading and primary button switches from Cinzel to Barlow, on the title screen, the creator, Load and Settings, and the festival title too. Nothing read `Cinzel-Variable.ttf` any more, so the owner had it dropped: the font, its import sidecar and `CINZEL-OFL.txt` are deleted.
- **Create Your Chieftain on the slab.** The creator sets `slab_page`, so it takes the drawers' limestone slab, the tally, the uppercase Barlow title and the hewn rule. The soot button and the borderless choice row now live in both themes (`_add_soot_and_choice`), so the creator's rows, Preview Voice and Awaken in the Valley look the same on the slab.
- **Objective strip.** The label is no longer cut at a fixed 360 px. It runs to its full length when the corner beside the resource strip has room and wraps to a second line when it does not. The wrapped height counts the theme's line spacing and the label's margins; without them Godot kept one line and trimmed it at UI scale 1.1. The layout runs again whenever the objective changes.
- **Guide checklist.** The `[ ]` and `[x]` boxes become ○ for a step to do, ✓ for a step done and – for a step passed by. `verify_opening_cavern` reads the new marks.
- **Tribal Command.** The squads read as a row of tabs, with the chosen one underlined in ochre. The standing order, Archers: Fire at Will and the Warhorn use the pressed ochre face, as an On toggle does in Settings. The green and salmon text is gone. The warband heading is a section title.
- **Custom Battle HUD.** The bone clock, the resource strip (stores, day and season) and the night "Rest at Hut" pill stay hidden in a battle; only Pause stays up there. The HUD drops away behind the results card. A downed unit's line reads "Abel is down." in a battle, not the campaign's Shaman advice. `verify_custom_battles` checks the hidden strip and the hidden HUD.

Checks, all exit 0 with no `FAIL`, `SCRIPT ERROR` or `Parse Error` lines (run j36c on the worktree, stamp `1215204014`):

- `verify_campaign_ui`, default and `--large-ui`, at 1600×900, 1280×720 and 1920×810: pass.
- `capture_ui_inventory`, both scales, all three sizes: 29 shots each.
- `verify_custom_battles`, both scales: 179 checks, up from 175 with the two new HUD checks.
- `verify_opening_cavern` 293 checks, `verify_boss_mechanics` 63, `verify_world_prompts` 63, build focus and the Build menu capture (15 shots): pass.
- After the wrap-height fix: `capture_ui_inventory` at 1.1 for 1600×900 and 1280×720, and at 1.0 for 1920×810 (j36d), plus `verify_campaign_ui --large-ui` at 1600×900 and 1280×720 (j36e).

Sheets: `scratch/job36-review/followup-*.png`, approved `37b6d61` on the left and this pass on the right.

## Owner answers (15 Dec)

1. Create Your Chieftain moves onto the limestone slab.
2. Every screen switches to Barlow; Cinzel leaves the UI.
3. Keep the theme built in code.
4. Keep the limestone texture as it is.
5. Fix the smaller gaps.

The follow-up pass does 1, 2 and 5 and comes back for review. The questions as asked:

## Questions for the owner

1. **Create Your Chieftain against its mockup.** The typography matches: the mockup also uses Cinzel small caps. The structure does not. There is no limestone slab, tally or divider header, and the chosen row has a left red bar instead of the chevron and sand wash. Skin Tone and Voice have no ochre underline, the preview is small, the inputs are plain rather than troughs, and the Fog toggle is plain. Should the creator move onto the slab like the drawers?
2. **One display font.** The pack's rule 6 asks for one display font across screens, but its own title and creator mockups use Cinzel while the HUD and Build mockups use Barlow. The light screens (title, creator, pre-campaign menus) still use Cinzel; Build, the HUD, the drawers and now Custom Battle use Barlow. Keep the split, or move everything to Barlow?
3. **`ochre_and_bone.tres`.** The pack's README asks for a shared `.tres`. The three themes (`create()`, `create_bone_ledger()`, `create_ochre()`) are built in code in `fallow_theme.gd`, with font variations and weights that a `.tres` would have to snapshot. My recommendation is to keep the code as the source of truth and, if wanted, export a `.tres` snapshot for editor previews.
4. **Limestone texture size.** A7 asks to downsize `panel_limestone_9slice.png` (957 KB, 880×888). Halving it would shrink the 9-slice corners the slab's 48 px margins are drawn from, so it is left alone. Re-export at a smaller size with the corners redrawn, or keep it?
5. **Smaller gaps seen in the captures, not changed here:**
   - The objective strip truncates at 1280×720 with the large UI ("& press [B] B…").
   - The guide checklist shows plain `[ ]` and `[x]` boxes. `verify_opening_cavern` reads that text, so drawing glyphs would change the verifiers.
   - Inside Tribal Command, the squad chips are still boxed, and "Archers: Fire at Will" is in green.
   - In Custom Battle, the HUD still shows the campaign resource strip, "Day 1" and campaign Event Log lines. It also stays up behind the results card, which is a session banner rather than a HUD modal.
