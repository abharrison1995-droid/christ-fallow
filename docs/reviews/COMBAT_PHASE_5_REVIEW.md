# Combat phase 5 · Weapon Bench

## Owner review

Open `scratch/p5/normal3/` for 90% and `scratch/p5/large2/` for 110%. Each folder contains full-size PNG captures plus two comparison sheets. I inspected both sheets at each scale.

- `range.jpg` shows every family. The first four panels show the twenty melee recipes at gear tier 3. Javelins, slings, the Wood Shield and Hide Wraps remain available.
- `flow.jpg` follows the Dino-Tooth Spear from a tier 1 lock through a tier 3 shortage, crafting and equipping. At one wood and zero bone the bench reports six wood and eight bone missing. Crafting spends seven wood, eight bone, three hide and three flint. Equipping consumes the new spear and returns the previous weapon to stock.
- `crafted.png` and `equipped.png` show the full drawer and resource HUD. Both actions fit above the fold at both scales. At 110% the lower Armory selectors require scrolling.

**Combat north star.** The bench shows the same mesh, length, mass and grip requirements that shape the physical swing. Players can compare leverage and weight before they equip. This phase leaves mouse response, momentum, follow-through and body motion unchanged.

## Interaction and implementation

Interact (default E) at a completed bench opens Colony → Crafting. Select a family and a recipe. The preview renders the actual gear in a separate, one-shot 3D viewport. Each model is framed individually, so use the stated lengths for size comparisons. A paired knife entry shows one blade and lists its individual mass. Obsidian uses the flint icon tinted violet and a text label.

The selected recipe stays visible after Craft. The action calls `FactionController.queue_craft` with the nearby bench. Locked and unaffordable recipes can still be inspected. The drawer updates its costs and controls as the inventory changes. Equip uses `GameState.equip_unit_item` and the regular inventory exchange. The six-slot Armory and the remote Crafting Pit queue remain available.

## Reproduction

Use a unique ID per row and pass each option as a separate string. Each run uses fresh application data and the shared GPU lock.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id "cfp5-$([guid]::NewGuid().ToString('N'))" `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_physical_combat.gd -CaseArgs @('--phase5','--large-ui')
```

| ID | Suite and options | Result |
|---|---|---|
| cfp5-normal3 | `verify_physical_combat --phase5` | 105 passed |
| cfp5-large2 | `verify_physical_combat --phase5 --large-ui` | 105 passed |
| cfp5-ladder1 | `verify_physical_combat --k1h-only` | 162 passed |
| cfp5-campaign1 | `verify_campaign_ui --large-ui` | Passed |
| cfp5-equipment4 | `verify_equipment_system` | 473 passed |

The two dedicated reviews sent the configured Interact key and used pointer events on the visible family, recipe, Craft and Equip controls. The tests check every ingredient deduction, stock and equipped ID for 28 weapons, then craft and equip the two gear entries. The K1h gate separately crafts each weapon through the bench and equips it through the original Armory selector. Normal campaign HUD and drawer navigation run in the large UI gate.

## Equipment gate

The [prior equipment exception](JOB_27_K1I_REVIEW.md) exercised a retired tap attack. The on-foot player now holds the club and drives it with the mouse. The updated test equips the War Club, holds both buttons and T, checks for no hit while chambering, then pushes forward at chest height against a defender 1.48 m away. It requires one damaging contact and checks the applied push and stagger against the impact computed from the measured speed, grip, stamina and level. The direction check follows the horizontal sweep. The approved legacy force table, roll, projectile and save checks remain in place.

The first two fixture attempts missed the chest. Taking the two-hand grip before pressing T and accounting for the right-hand offset put the tip on target. The third run matched the push magnitude and stagger but assumed an axis-aligned hit. The final run measured 5.37 m/s at contact, 12.78 m/s push, 0.99990 alignment with the swing and 0.407 s stagger.

All five accepted cases exited 0 with the suite pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines across console and stderr. Existing material warmup and shutdown messages remain. `git diff --check` passed. Phase 5 awaits owner approval.
