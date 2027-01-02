# S1: F03 recover reserved smithing after bench loss

Conditional GO isolated --smith-order-review --whole-day-custody-review. Base 51c353c3ec486382caa0cc66a609c249691ac39e; runtime 3b675e456905ae279cfd80a196e595691be041bd. Original paid order and recipe/worker/work remain authoritative. Missing station before pickup permits existing cancel/refund. After pickup / during work, same material claim becomes physical stranded bundle; explicit Resume paid order here at a nearby owned complete bench changes station without payment or refunded inputs. Original work retained; native collection, work, delivery and cleanup unchanged. Output transit unaffected. No save schema changes.

129/129 final selected checks, both rosters 31+31, prior smith 23+23 (feature on/off) and worker tool 21. Exit0 empty stderr. Actual destroyed bench before pickup, in transit, partial working; remote/ruined replacement refused; actual replacement crafting UI; same id, paid Hide and exact two deliveries, cold save/load while stranded. Fixture places actors and buildings but actual NPC movement/work and paid native orders. New disruption of a paid tool service, multiple replacement benches, obstruction/wounded recovery, manual controller and integration refactor held.

## dayreview-s1smith-recovery01
Exit: 0; stderr bytes: 0
S2 SMITH UI PASSED (31 checks)
Console SHA256: 421683EBD4303E6AB43FC145461EE9C78E463076B77A3FE2DA4D7798121A3DFA
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Recovery opt-in and native nav ready
PASS First order pays before pickup
PASS Destroyed pre-pickup bench preserves paid fetching order
PASS Only pre-pickup order refunds once
PASS Second actual paid order
PASS Actual smith has collected paid materials
PASS Lost bench physically strands collected material
PASS Same paid order, visible bundle, no output or refund
PASS Post-pickup cancel and ruined bench rejected
PASS s1-bench-lost-bundle (1600, 900)
PASS Remote replacement is refused
PASS Actual replacement bench opens crafting
PASS Actual bench button family:Gear
PASS Actual bench button recipe:hide_wraps
PASS Explicit resume paid order button available
PASS s1-rebind-ui (1600, 900)
PASS Actual bench button smith:redirect
PASS Rebind changes only station, no new charge
PASS Same inputs recovered, worked, delivered at replacement
PASS First recovered output credited exactly once
PASS Third paid order begins
PASS Actual partial native work
PASS Working materials become physically stranded on bench loss
PASS Partial work and one paid input charge retained
PASS Save interrupted paid order
PASS Cold reload interrupted smith order
PASS Cold restore preserves exact work and custody
PASS One explicit station reassignment after reload
PASS Restored paid partial work completes at real replacement bench
PASS Exact two total delivered, no duplicate material, no terminal refund

## dayreview-s1smith-default01
Exit: 0; stderr bytes: 0
S2 SMITH UI PASSED (31 checks)
Console SHA256: BED1EB413F740B05342F16ACE321AEF0416905169DB0BB0D17484933C8576BFE
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Recovery opt-in and native nav ready
PASS First order pays before pickup
PASS Destroyed pre-pickup bench preserves paid fetching order
PASS Only pre-pickup order refunds once
PASS Second actual paid order
PASS Actual smith has collected paid materials
PASS Lost bench physically strands collected material
PASS Same paid order, visible bundle, no output or refund
PASS Post-pickup cancel and ruined bench rejected
PASS s1-bench-lost-bundle (1600, 900)
PASS Remote replacement is refused
PASS Actual replacement bench opens crafting
PASS Actual bench button family:Gear
PASS Actual bench button recipe:hide_wraps
PASS Explicit resume paid order button available
PASS s1-rebind-ui (1600, 900)
PASS Actual bench button smith:redirect
PASS Rebind changes only station, no new charge
PASS Same inputs recovered, worked, delivered at replacement
PASS First recovered output credited exactly once
PASS Third paid order begins
PASS Actual partial native work
PASS Working materials become physically stranded on bench loss
PASS Partial work and one paid input charge retained
PASS Save interrupted paid order
PASS Cold reload interrupted smith order
PASS Cold restore preserves exact work and custody
PASS One explicit station reassignment after reload
PASS Restored paid partial work completes at real replacement bench
PASS Exact two total delivered, no duplicate material, no terminal refund

## dayreview-s1smith-prior-on01
Exit: 0; stderr bytes: 0
S2 SMITH ORDER PILOT PASSED (23 checks)
Console SHA256: 5F88476F398BF40A95E1BE5CE36807E10A17FBD953E8FB730473099BA11E9CD3
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Native navigation ready
PASS Two actual eligible smith workers
PASS Native commission accepts paid order
PASS A single stable smith is reserved
PASS No instant gear or duplicate native pit queue
PASS Second commission refused without debiting
PASS Pre-pickup cancellation returns payment once
PASS Replacement order has new stable identity
PASS 01-smith-work (960, 540)
PASS Native worker walks input-to-bench and output-to-depot
PASS Native bundle prop and working animation state
PASS Exact one finished item deposited
PASS No duplicate stock after additional ticks
PASS Native delivered order saves
PASS Second physical order commissioned after terminal completion
PASS Second actual result enters output transit
PASS In-transit item not available in stock
PASS Save actual in-transit order receipt
PASS Role interruption strands original paid output without credit
PASS Recoverable output bundle exists in world
PASS Replacement smith recovers and delivers the same result once
PASS Terminal cleanup removes stranded prop and cannot duplicate

## dayreview-s1smith-prior-off01
Exit: 0; stderr bytes: 0
S2 SMITH ORDER PILOT PASSED (23 checks)
Console SHA256: BF6459CD10C8C090E5EE6D997F6E78691079B434A530D16E78256AF010D49178
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Native navigation ready
PASS Two actual eligible smith workers
PASS Native commission accepts paid order
PASS A single stable smith is reserved
PASS No instant gear or duplicate native pit queue
PASS Second commission refused without debiting
PASS Pre-pickup cancellation returns payment once
PASS Replacement order has new stable identity
PASS 01-smith-work (960, 540)
PASS Native worker walks input-to-bench and output-to-depot
PASS Native bundle prop and working animation state
PASS Exact one finished item deposited
PASS No duplicate stock after additional ticks
PASS Native delivered order saves
PASS Second physical order commissioned after terminal completion
PASS Second actual result enters output transit
PASS In-transit item not available in stock
PASS Save actual in-transit order receipt
PASS Role interruption strands original paid output without credit
PASS Recoverable output bundle exists in world
PASS Replacement smith recovers and delivers the same result once
PASS Terminal cleanup removes stranded prop and cannot duplicate

## dayreview-s1smith-tools01
Exit: 0; stderr bytes: 0
S3 WORKER TOOL PILOT PASSED (21 checks)
Console SHA256: F6DB72CC30437543F2E96625E301F32B2BB212BF1D7C6F385EECB18B1551ED57
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Native navigation ready
PASS Real native NPC tree found
PASS One actual worker has one starter tool instance
PASS Each real completed load consumes at most one tool use
PASS Each real completed load consumes at most one tool use
PASS Each real completed load consumes at most one tool use
PASS Spent tool falls back to slow work with no smith or bench
PASS Fallback generated a real smaller load
PASS Fallback cargo actually delivered before role reassignment
PASS Role change does not renew or wear the tool
PASS Auto repair paid once with exact owner/tool identity
PASS Delivered repair waits for worker physical collection
PASS 01-tool-service-ready (960, 540)
PASS One repaired tool physically collected, same serial
PASS Replacement commission pays distinct fictional game cost once
PASS No teleport reset before replacement pickup
PASS Native save contains replacement receipt awaiting pickup
PASS Replacement collected once, fresh serial and capacity
PASS Native tool state and smith orders save
PASS 02-roster-tool-condition (960, 540)
