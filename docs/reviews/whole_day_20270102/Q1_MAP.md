# Q1: F01 map inspection vs navigation

Conditional GO for isolated optional review. No global activation. Base b343e3b97f76c599a167a6d42cc02dcc7e1aee19; runtime 98635552438602e2c8eb4c611443fc9ef2af3199. With --whole-day-interaction-review, click on a visible/disclosed camp consumes only inspection; separate Set route invokes the original waypoint setter with the disclosed marker. Ground clicks, rally/scout/squad priority, original flag-off click route and native O4 selection are retained. No new save fields or travel authority.

Final Godot 4.8 Forward+ cases, clean exact runtime, 374/374 selected checks total. Full cold title Continue and opening liberation path included, not a manual playtest. Large map UI at 1600x900; actual O4 route controls at 1280x720 large size. Pointer and existing keyboard paths verified; complete pad usability and later map-polish sibling integration remain unqualified. Candidate remains opt-in.

## dayreview-q1map-on02
Exit: 0; stderr bytes: 0
MAP FOG VERIFICATION PASSED (63 checks)
Console SHA256: 0F511B8BD84A29E806B493B7F30908F08F173573AF6EAC5E121DEA620955A10C
Command:
~~~
$env:APPDATA = 'C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-on02' $env:CHRIST_FALLOW_QA_APPDATA = 'C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-on02' & "C:\Users\Typhoon v1\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" "--path" "C:\Users\Typhoon v1\Desktop\christ-fallow-whole-day-q1" "--rendering-method" "forward_plus" "--rendering-driver" "vulkan" "--resolution" "1600x900" "--disable-vsync" "--fixed-fps" "60" "--quit-after" "15000" "--log-file" "C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-on02\godot.log" "--script" "res://scripts/tools/verify_settlement_map_hover.gd" "--" "--height-dir=C:\Users\TYPHOO~1\AppData\Local\Temp\cf-o4b-tiles" "--out-dir=C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-on02\cap" "--whole-day-interaction-review" "--opening-wayfinding-review" "--large-ui" commit=98635552 dirty=0
~~~
Selected assertions:
PASS Inspecting home preserves an existing waypoint
PASS Pinned card exposes an explicit route action
PASS Capture map-inspect-existing-route
PASS Explicit Set route replaces waypoint with disclosed camp
PASS Inspecting a stale rival retains the existing waypoint
PASS Explicit route uses the stale disclosed position
PASS Armed rally suppresses the card
PASS Armed scout suppresses the card
PASS Native title Continue restores exact stale intel

## dayreview-q1map-off02
Exit: 0; stderr bytes: 0
MAP FOG VERIFICATION PASSED (58 checks)
Console SHA256: FA61958A33D912601D3BE75850146C9FA68EACB3BF2936C17F0C214E45423668
Command:
~~~
$env:APPDATA = 'C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-off02' $env:CHRIST_FALLOW_QA_APPDATA = 'C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-off02' & "C:\Users\Typhoon v1\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" "--path" "C:\Users\Typhoon v1\Desktop\christ-fallow-whole-day-q1" "--rendering-method" "forward_plus" "--rendering-driver" "vulkan" "--resolution" "1600x900" "--disable-vsync" "--fixed-fps" "60" "--quit-after" "15000" "--log-file" "C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-off02\godot.log" "--script" "res://scripts/tools/verify_settlement_map_hover.gd" "--" "--height-dir=C:\Users\TYPHOO~1\AppData\Local\Temp\cf-o4b-tiles" "--out-dir=C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1map-off02\cap" "--opening-wayfinding-review" "--large-ui" commit=98635552 dirty=0
~~~
Selected assertions:
PASS Flag off retains original click-to-route behaviour
PASS Armed rally suppresses the card
PASS Armed scout suppresses the card
PASS Native title Continue restores exact stale intel

## dayreview-q1-opening02
Exit: 0; stderr bytes: 0
OPENING CAVERN VERIFICATION PASSED (253 checks)
Console SHA256: CD1DA7CF502D3904722C77D048365EA47FAD8AF3214B968C4D16ED585F53FD40
Command:
~~~
$env:APPDATA = 'C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1-opening02' $env:CHRIST_FALLOW_QA_APPDATA = 'C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1-opening02' & "C:\Users\Typhoon v1\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe" "--path" "C:\Users\Typhoon v1\Desktop\christ-fallow-whole-day-q1" "--rendering-method" "forward_plus" "--rendering-driver" "vulkan" "--resolution" "1600x900" "--disable-vsync" "--fixed-fps" "60" "--quit-after" "55000" "--log-file" "C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1-opening02\godot.log" "--script" "res://scripts/tools/verify_first_liberation.gd" "--" "--height-dir=C:\Users\TYPHOO~1\AppData\Local\Temp\cf-o4b-tiles" "--out-dir=C:\Users\TYPHOO~1\AppData\Local\Temp\cfo10w30\dayreview-q1-opening02\cap" "--physical-inventory-review" "--smith-order-review" "--worker-tools-review" "--army-upkeep-review" "--opening-shield-lesson-review" "--opening-transition-review" "--opening-contextual-lessons-review" "--opening-wayfinding-review" "--normal-roster" "--whole-day-interaction-review" commit=98635552 dirty=0
~~~
Selected assertions:
PASS Report does not automatically start a route or fight
PASS Track camp selects exactly one waypoint without automatic travel
PASS Inspecting home does not clear the tracked liberation route
PASS Separate route action is available
PASS Route controls fit 1280x720 large UI
PASS One native waypoint beacon and distance, no competing guide beacon
PASS Malformed route choice falls back to home
PASS The title offers Continue with camp route selected
PASS Continue mounts the saved campaign with camp route selected
PASS Cold Continue restores the same actual camp waypoint
PASS Explicit camp route replaces the tracked route once
PASS Home clears only the camp waypoint
PASS Home does not erase a manually selected waypoint
PASS Home choice saves without fabricated route
PASS Liberated camp cannot restore an obsolete hostile waypoint

