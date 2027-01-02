# P1: F10 blocked party return recovery

Conditional GO under --personal-party-roster-review --whole-day-party-recovery-review. Base cc7d076ba475337827a76c2468026a8a855742e1; runtime 88456959dd784178de1c547b19d0bb51133c41a9. A return without real owned home/fire remains in existing duty state, shows No home available, and can explicitly recall to party only while safe; existing Follow resumes same resident and slot. No teleport, remote role release, extra party member, new save field or changes to normal returns. Protected/wounded and session constraints remain.

128/128 final checks: native blocked return 19/19 in each roster, existing duty and smith 45/45 on and off; exit0 empty stderr. Actual two residents home/fire destroyed during return, native cold reload, real inspector click recall, genuine following, second resident resumes return to rebuilt hearth and work only at arrival. Existing injury/death and paid smith locks remain passing. Direct blocked-wound/protected companion, manual controller and refactor integration remain held.

## dayreview-p1blocked-return01
Exit: 0; stderr bytes: 0
P1 PERSONAL PARTY 19 checks, 0 failures
Console SHA256: ED3E42A7DB7567C1A7F2F69A1773CC434B2287975DD063327055DC5A8CB315DB
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Recall opt-in and navigation ready
PASS Two real assigned bed claims
PASS Two original residents join
PASS Both leave party toward real homes
PASS Recall unavailable while home is valid
PASS Lost home and last fire block both returns, roster remains
PASS No job handoff while blocked
PASS Save both blocked native return records
PASS Cold load blocked party return
PASS Same residents, possessions and blocked duty after reload
PASS Inspector explains blocked return and presents recall
PASS p1-recall-blocked (1600, 900)
PASS Actual recall retains same actor and party slot
PASS Recalled actor genuinely follows again and retains duty
PASS Rebuilt hearth automatically unblocks the original returning resident
PASS Second resident reaches new hearth before work releases
PASS Ordinary role assignment only after physical return
PASS Final roster state persists

## dayreview-p1blocked-default01
Exit: 0; stderr bytes: 0
P1 PERSONAL PARTY 19 checks, 0 failures
Console SHA256: 149058852AEFC44E9E1DAD386954B4DC3B5E160CEB212483DC93FE572903CB12
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Recall opt-in and navigation ready
PASS Two real assigned bed claims
PASS Two original residents join
PASS Both leave party toward real homes
PASS Recall unavailable while home is valid
PASS Lost home and last fire block both returns, roster remains
PASS No job handoff while blocked
PASS Save both blocked native return records
PASS Cold load blocked party return
PASS Same residents, possessions and blocked duty after reload
PASS Inspector explains blocked return and presents recall
PASS p1-recall-blocked (1600, 900)
PASS Actual recall retains same actor and party slot
PASS Recalled actor genuinely follows again and retains duty
PASS Rebuilt hearth automatically unblocks the original returning resident
PASS Second resident reaches new hearth before work releases
PASS Ordinary role assignment only after physical return
PASS Final roster state persists

## dayreview-p1prior-on01
Exit: 0; stderr bytes: 0
P1 PERSONAL PARTY 45 checks, 0 failures
Console SHA256: 04D41DC4359352592F446DF7519B30B00F165018F58D43A14FF2B52988DBBC47
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Two actual residents own distinct home slots
PASS Native inspector offers Join for eligible resident
PASS Actual inspector button joins the same resident
PASS Second native resident joins in order
PASS Duplicate and chief rejected
PASS No identity, job, gear, or population change
PASS Party member cannot also receive a job
PASS Party warrior excluded from army selection
PASS Warhorn cannot turn a personal follower into army militia
PASS Existing load is not discarded or transferred
PASS Four ordinary companions fill the pilot
PASS Fifth companion refused
PASS Joining does not spend or grant faction stock
PASS Live inspector shows correct duty and four companions
PASS p1-inspector-party (1600, 900)
PASS Party control fits 1280x720 large UI
PASS p1-inspector-large (1280, 720)
PASS Member walks with native navigation towards chief
PASS p1-follow (1600, 900)
PASS Return starts but keeps work blocked
PASS No role handoff while travelling home
PASS Save ordered members and return state
PASS Native v5 party snapshot validates
PASS Return duty persisted on exactly the native record
PASS Ambiguous order cleared rather than assigning another resident
PASS Legacy snapshot remains valid
PASS Fresh mount loads campaign slot through native Continue loader
PASS Cold restore preserves native ids, order and return
PASS Native identity and possessions persist
PASS Actual return reaches the assigned home before work resumes
PASS Returned member takes an ordinary settlement job
PASS Same resident rejoins at end of ordered roster
PASS Native wound suspends orders while identity remains
PASS Native death removes member once
PASS Post-death roster saves
PASS Dead member not serialized as a second living identity
PASS Free resident becomes native smith normally
PASS Party duty makes smith unavailable for new orders
PASS Smith must physically return before taking work
PASS Return restores smith availability without changing role
PASS Native paid order commissioned after duty ends
PASS Pending paid smith cannot be recruited or refunded
PASS Physical paid equipment delivery completes exactly once
PASS Smith can rejoin after native delivery without duplicate gear

## dayreview-p1prior-off01
Exit: 0; stderr bytes: 0
P1 PERSONAL PARTY 45 checks, 0 failures
Console SHA256: 1D2C377B48FBCED9B84AE19667C4CDC2923FA801C64BA611CDE3326937C171D0
Command:
~~~
System.Object[]
~~~
Selected assertions:
PASS The valley start builds the player nodes (30)
PASS Two actual residents own distinct home slots
PASS Native inspector offers Join for eligible resident
PASS Actual inspector button joins the same resident
PASS Second native resident joins in order
PASS Duplicate and chief rejected
PASS No identity, job, gear, or population change
PASS Party member cannot also receive a job
PASS Party warrior excluded from army selection
PASS Warhorn cannot turn a personal follower into army militia
PASS Existing load is not discarded or transferred
PASS Four ordinary companions fill the pilot
PASS Fifth companion refused
PASS Joining does not spend or grant faction stock
PASS Live inspector shows correct duty and four companions
PASS p1-inspector-party (1600, 900)
PASS Party control fits 1280x720 large UI
PASS p1-inspector-large (1280, 720)
PASS Member walks with native navigation towards chief
PASS p1-follow (1600, 900)
PASS Return starts but keeps work blocked
PASS No role handoff while travelling home
PASS Save ordered members and return state
PASS Native v5 party snapshot validates
PASS Return duty persisted on exactly the native record
PASS Ambiguous order cleared rather than assigning another resident
PASS Legacy snapshot remains valid
PASS Fresh mount loads campaign slot through native Continue loader
PASS Cold restore preserves native ids, order and return
PASS Native identity and possessions persist
PASS Actual return reaches the assigned home before work resumes
PASS Returned member takes an ordinary settlement job
PASS Same resident rejoins at end of ordered roster
PASS Native wound suspends orders while identity remains
PASS Native death removes member once
PASS Post-death roster saves
PASS Dead member not serialized as a second living identity
PASS Free resident becomes native smith normally
PASS Party duty makes smith unavailable for new orders
PASS Smith must physically return before taking work
PASS Return restores smith availability without changing role
PASS Native paid order commissioned after duty ends
PASS Pending paid smith cannot be recruited or refunded
PASS Physical paid equipment delivery completes exactly once
PASS Smith can rejoin after native delivery without duplicate gear
