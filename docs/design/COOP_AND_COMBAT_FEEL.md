# Two-player co-op and combat feel

> Co-op tickets N0–N6 (Jobs 22–26) and combat feel K0–K1 (Job 27). The transport prototype is in [COOP_TRANSPORT_SPIKE.md](COOP_TRANSPORT_SPIKE.md). Split from the V1 additions plan on 7 Dec 2026. Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Code references name the file and symbol. They were resolved at baseline `8b9adb0` and point to the modules split out before Job 4 (7 Dec 2026).

## What exists and what's missing

### 1E. Two-player co-op

**Exists:** nothing for networking. The code has no `multiplayer`, `@rpc`, ENet or synchronizer use.

**Single-player coupling:**
- 71 calls to `get_faction_leader(0)` across 36 files, not counting verifiers
- 80 references to `player_controller`
- 38 uses of `is_player_controlled`
- About 118 checks for faction 0

Before N1 every squad command selected from all faction-0 warriors (`combat_command_system.gd` `_selected_squad()`), and Follow, Hold and Rally all anchor on the one leader.

**Still open after N1:** two-connection transport verification, host-authoritative world actions, replication, reconnect and co-op rules.

## Locked requirements and proposed defaults

| Locked (from the brief) | Proposed default (needs owner sign-off) |
|---|---|
| Co-op: one tribe, P1 hosts as Chieftain, P2 has a persistent character, gear and squad. One commander per warrior, explicit transfer. No order silently reaches the other player's units. Host-owned state and saves. Slots independent of connection IDs. Prove on an isolated slice, then two real internet connections. Separate tribes and PvP come after V1. Don't block solo work | **Owner (6 Dec): P2 can use anything P1 can.** That covers Hollow Jaw, the Waking Hollow, building, recruiting, crafting, mounts, flight and diplomacy. Proposed defaults:<br>- Save, load, manual pause and quitting stay with the host, as hosting functions.<br>- Menus don't pause.<br>- Sleep needs both players at a bed or the host's consent.<br>- A co-op New Game starts both players in the Waking Hollow, and the world stays held until both have left.<br>- Interiors are shared. Either player can be inside Hollow Jaw while the other is outside.<br>- P2 goes down and can be rescued. On death P2 respawns at the Campfire with their gear. Any respawn penalty is still open |

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes are marked as follows:

- **S** — scripted Forward+ verifier
- **R** — rendered capture or playtest
- **N** — real network test
- **O** — owner approval

### Combat feel (owner note, 6 Dec)

**Owner note, from playtest A:** combat needs more of a Half Sword feel. Once you've clicked, the camera shouldn't move as much, and the mouse should manipulate the weapon or fist directly. This is a later combat polish phase, not a blocker.

**K0 — Weapon manipulation spike.**
- **Hold to manipulate:** holding the attack button enters a manipulation stance. Camera look is damped hard (start at about 15–20% of normal sensitivity, tuned with the owner), and mouse movement drives the weapon tip or fist instead.
- **Arm drive:** a target point inside a reach cone in front of the Chieftain, solved onto the right arm with two-bone IK (SkeletonIK3D or a small custom solver; confirm in the spike). It works in both first-person (viewmodel) and third-person.
- **Hits come from motion:** damage and knockback scale with the tip or fist speed at contact, so a fast, committed sweep hits hard and a slow push barely registers. Releasing the button returns to normal look.
- **Keep:** the hit-stop, swings stopping on rock, per-swing `hit_ids` (one swing, one credit, so harvesting from Job 1 still grants once per stroke), the Hand.L torch loan, and line-of-sight checks. The Hunting Bow keeps its own draw and release. Mounted combat and NPC combat (O18 AI) are unchanged in K0.
- **Scope:** Chieftain with fists and one weapon (Stone Spear) at the camp 0 training spot and in one cave room.
- **Save risk:** none; it is input and presentation only.
- **Acceptance:** S (`verify_chieftain_combat`, `verify_first_person_pov`, the cave suite and `verify_player_gathering` unchanged or updated with the new input), R captures in both views, and O decides whether it feels right before K1.

**K1 — Scale-out.** All melee weapons and fists, a Preferences toggle between the classic swing and manipulation, controller fallback, and re-tuning of Bone-Tooth and the Hollow Jaw guardian against the new hits. Active ragdoll and full physics bodies stay out of scope unless the owner asks.

**Owner, 15 Dec:** K0 is a go. Held melee is how the Chieftain fights; NPCs keep their authored attacks. The owner asks for active ragdoll and physical bodies, so K1 now includes them: weapons stop on bodies and walls instead of passing through, and struck bodies react physically. Its spec is still to write.

### Co-op

**N0 — Transport spike.**
- **Status (6 Dec 2026): localhost prototype built and verified on Godot 4.3.** Reuse the scratch project for the remaining two-connection test. [Prototype, results, and internet test](COOP_TRANSPORT_SPIKE.md)
- **Setup:** a scratch Godot 4.3 project only.
- **Build on Godot's high-level multiplayer** (`MultiplayerAPI`, RPCs and synchronizers over a `MultiplayerPeer`), so the transport can be swapped without touching game code.
- **Candidates, in the order to test:**
  1. **ENet plus Godot's built-in `UPNP`.** No dependencies. It works when the host's router allows UPnP or a manual port forward. It fails behind CGNAT, which many mobile and some fibre connections use.
  2. **Steam relay via GodotSteam's multiplayer peer (GDExtension).** It gets through NAT and CGNAT and comes with friend invites. It needs Steam distribution and an app ID (app 480 works for testing), and a GDExtension binary checked against the binary budget. Confirm a Godot 4.3 build.
  3. **WebRTC with STUN and TURN.** Only needed off Steam, and it needs a hosted signalling and TURN server, which is an ongoing cost. Not pursued (see below).
- **Decided (owner, 6 Dec):** the game goes to Steam eventually, but co-op is playtested before that. So the transport comes in two stages:
  - **Playtests: ENet plus UPnP**, with join-by-IP and a manual port-forward fallback in the host screen. If either connection is behind CGNAT, the owner runs a free overlay network (Tailscale or ZeroTier) for the playtest. That needs no game code, because ENet just sees a reachable address.
  - **Release: the Steam relay** (N6), swapped in under the same `MultiplayerAPI` once a Steamworks app ID exists. ENet stays as the LAN and direct-IP option.
  - WebRTC with TURN is dropped.
- **Measure** across two real internet connections, at least one behind NAT or CGNAT: connect success, RTT and reconnect. Record which connections needed UPnP, a port forward or the overlay. Optionally repeat one session on the Steam relay with test app 480, to confirm the GodotSteam peer builds against Godot 4.3 before N6.
- **Acceptance:** N, and O confirms playtest connectivity is good enough to start N1.

**N1 — Player slots and commander (safe in solo).**
- **Unit field:** `commander_slot`, default 1.
- **Faction slots:** faction 0 gets `player_slots`, where slot 2 holds `{unit_id, token_hash, name}`. The client keeps its token in its own Preferences; slots never key on a connection ID.
- **Commands:** `_selected_squad()` (`combat_command_system.gd`) filters by slot. Follow, Hold and Rally anchor on that commander. Warhorn militia stays with slot 1.
- **Transfer:** an explicit Transfer action in the Inspector and Roster.
- **Save risk:** medium. Optional fields; when missing, everything belongs to slot 1.
- **Acceptance:** S two-slot solo harness where orders from one slot never reach the other's units.

**N1 as built locally (Job 23).** The latest queue and playtest plan allow the solo harness independently of the N0 internet test. Slot 1 resolves the current Chieftain. Faction zero stores a string key `"2"` for JSON stability. Registration takes a digest and an adult warrior. The joining client's Preferences generate and persist the token on demand. The solo harness simulates this locally. Transport and reconnect authentication stay open.

Each commander owns a separate command context for selection, rider formation, Rally, orders and fire discipline. The Inspector and Roster explicitly move warriors between squads and reset them to Follow. Warhorn belongs to the host. Old saves default to slot 1. See the [review](../reviews/JOB_23_PLAYER_SLOTS_REVIEW.md).

**N2 — Host-authority seams.**
- **Interiors per actor:** `GameState.active_interior()` (`game_state.gd` `active_interior()`) assumes one player. Route per actor through `interior_at()`. The torch loan, cave camera, map focus and `is_world_held()` must handle two players: the world is held only while every player is inside the Waking Hollow.
- **Audit:** sort the 71 `get_faction_leader(0)` calls into "the Chieftain" and "any player character".
- **Routing:** send world actions (harvest, place, interact, attack intent, orders) through GameState functions that take an actor or slot.
- **Remote input:** add a remote-input controller on the host for P2.
- **Acceptance:** S, with solo behaviour unchanged across the full Forward+ regression set.

**N2 cloud checkpoint (Job 24).** The host routes inputs through GameState for the bound character. `RemoteInputController` reuses the on-foot controller without registering as the host camera. Proximity, band streaming and solid physics cells include both actors. Interior location resolves by actor position. Hollow Jaw retains one expedition at a time and loans its torch to the entrant. Guest entry blocks saving until they exit because v5 describes a Chieftain expedition. Waking Hollow story transitions stay with the Chieftain. The world runs while a guest remains outside. See the [scope, test results and open work](../reviews/JOB_24_HOST_ACTIONS_REVIEW.md).

**N3 — Isolated slice.**
- **Scene:** one camp, one shared node, one warrior per player, with host-authoritative replication.
- **Tests:**
  - simultaneous orders
  - both players competing for the last yield through G0's authority
  - building and fighting
  - reconnecting to the same character and squad
  - restarting from the host save
  - P2 entering an interior while P1 stays outside, both inside, and a save and reload with one player inside
- **Acceptance:** N on localhost first, then across two real internet connections. O gives the go or no-go.

**N4 — Co-op rules document.** Starts from the owner's rule that P2 can use anything P1 can. It covers shared resources, the host-only session controls, sleep, travel and shared interiors, the co-op Waking Hollow, death and the respawn penalty, and squad caps. Owner approves.

**N5 — Full-valley co-op.** Only after N3 and the owner's go.

**N6 — Steam relay and invites.** After the owner's co-op playtest and once a Steamworks app ID exists.
- **Add GodotSteam** as a GDExtension under `addons/`, at a build confirmed for Godot 4.3. Check every binary against the 25 MB per-file limit and the budget hook.
- **Swap the peer** to GodotSteam's multiplayer peer behind the same host and join flow. No game code changes beyond the network layer.
- **Steam flow:** host creates a friends-only lobby, friends join by invite or the overlay, and a rejoin returns P2 to the same slot through N1's token.
- **Keep ENet** for LAN and direct IP. With Steam not running, the game falls back to it with a clear message.
- **Acceptance:** N, with the N3 tests repeated over the Steam relay on two real connections, including one behind CGNAT. O signs off.
