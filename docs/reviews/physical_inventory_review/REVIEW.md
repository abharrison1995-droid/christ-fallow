# S1 | Physical inventory and real depot access — review candidate

Base: fe8f0089466874c2a4417e69308c70f87835e3d3 (Little Steve's cumulative settlement review). Opt-in: --physical-inventory-review. No overhaul or Big Steve refactor changes; no balance changes or default activation.

## What was built
- Reuse native 24-slot Pack and exact native resource authority. Ordinary loose node, gathered timber/stone pieces and berry receipts are retained in the player pack. Trial ordinary material limit: 20 units, preserving fractional values and leaving existing larger loads grandfathered.
- Full ordinary hand pickups reject before decrementing the resource node. Full loose harvest stays recoverable instead of crediting the treasury.
- Withdrawal and deposit require physical reach of an intact, constructed, owned Campfire, Storage Mound or Forager Lodge. A settlement coordinate or foreign/unbuilt/ruined depot does not qualify. Existing founding stock still pays the first native Campfire.
- New field materials retain an optional uncredited marker through stack, split, drop, recovery and save. At delivery, newly gathered production is recorded once; returned stock is a transfer, not new production.
- Existing authored cave, wildlife loot, rare reward and equipment authority is intentionally not migrated by this pilot. Existing NPC cargo rules, weight for nonmaterial gear, multi-site custody, remote pack-equipment exchange, new recipes and wear are held. Trial limit is a hypothesis, not economy tuning. No campaign defaults change.

## Actual Windows Godot 4.8 Forward+ results
- physicalinventoryreview02: 44/44, exit 0, no stderr. E hand gathering, K pack, rejected full second hand node and loose pieces, exact depot gate (foreign/blueprint/destroyed), real storage credit, transfer vs production, split/drop, cold scene rebuild, 1280x720 at 1.1 UI, actual first Campfire and exact starter costs.
- physicalinventorycontinue01: 10/10, exit 0, no stderr. Fresh isolated save slot, actual keyboard/title Continue, restored quantities and provenance, real restored depot contact, repeat delivery refusal.
- physicalinventorylegacy01: 74/74, exit 0, no stderr. Unflagged native Pack regression including warm/cold load, malformed saves, old equipment behavior and loot.
- 128/128 final selected checks (initial exploratory 26 excluded), three real engine runs. First camp was placed through the native blueprint authority with a validated terrain point, not manual freeplay. The full-cap fixture and some buildings were spawned by the verifier; player E/K and real title Continue exercised directly.
- Screenshot captures: actual field pack, real depot and 1.1 UI scale; no absolute performance acceptance claim.

## Integration
Conditional GO for opt-in player ordinary gathering/depot review, not live default. Integrator must reconcile moved entry points after the refactor and re-run the tests on the real combined candidate before promotion. Preserve original tutorials, native cave reward authority, prior hunt/raid logistics and Half Sword combat. Keep NPC multi-site/lost/reassigned carrier handling, one gear item proposal and actual 15/30/60-minute tests as further gates.
