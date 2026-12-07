# Job 22 co-op transport spike

The localhost prototype was built and verified on 6 December 2026 with Godot `4.3.stable.official.77dcf97d8`. The two-connection internet test remains open. Use the existing project at `%LOCALAPPDATA%\ChristFallowQA\coop-transport` on the development PC. It runs headless and contains its own `project.godot`, `main.gd`, `transport.gd`, and `run-loopback.ps1`.

The prototype uses `MultiplayerAPI` RPCs over an `ENetMultiplayerPeer`. The client joins twice with a fresh peer, measures five reliable RPC round trips per join, and observes the disconnect before rejoining. Logs contain connection time and each session's minimum, median, and maximum application RTT. The RTT includes Godot's multiplayer polling and frame timing. [Godot 4.3 ENet documentation](https://docs.godotengine.org/en/4.3/classes/class_enetmultiplayerpeer.html)

## Verified on localhost

```powershell
$scratch = Join-Path $env:LOCALAPPDATA 'ChristFallowQA/coop-transport'
powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $scratch 'run-loopback.ps1')
powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $scratch 'run-loopback.ps1') -Port 27574
```

| UDP port | First connect | Reconnect | Median RTT by session |
|---|---:|---:|---:|
| 27573 | 9.84 ms | 12.66 ms | 16.21 ms, 8.51 ms |
| 27574 | 10.71 ms | 13.17 ms | 9.17 ms, 9.19 ms |

Both runs exited `0` with `LOOPBACK PASS`. In each run the host and client reported the same two distinct peer IDs and five replies per peer. The runner also verified that an absent host times out with exit `1` and that requesting UPnP on a loopback bind is rejected with exit `2`. There were no script or engine errors. Raw logs are in the scratch project's `runs\20261206-221946-541` and `runs\20261206-221952-276` directories.

## Remaining verification on two internet connections

Copy `project.godot`, `main.gd`, and `transport.gd` to the same scratch location on the second computer, or set `$scratch` to the folder you used. Resolve the installed Godot 4.3 console executable on each machine.

```powershell
$scratch = Join-Path $env:LOCALAPPDATA 'ChristFallowQA/coop-transport'
$godot = if ($env:GODOT_EXE) {
    $env:GODOT_EXE
} else {
    Join-Path $env:LOCALAPPDATA 'Godot/Godot_v4.3-stable_win64_console.exe'
}
```

On the host, start a 180-second test window. The opt-in `--upnp` flag requests a five-minute UDP mapping and attempts to delete it when the test exits. Wait for `HOST_READY` and record whether the router returned `UPNP_MAPPED` or a discovery or mapping failure. [Godot 4.3 UPnP documentation](https://docs.godotengine.org/en/4.3/classes/class_upnp.html)

```powershell
& $godot --headless --path $scratch --script res://main.gd -- host --bind=0.0.0.0 --port=27573 --timeout=180 --upnp
```

On the second connection, set `$hostAddress` to the host's reachable address and run the probe. For a manual UDP forward or an existing overlay network, use the same host command with `--upnp` omitted and give the client the applicable public or overlay address.

```powershell
& $godot --headless --path $scratch --script res://main.gd -- client "--address=$hostAddress" --port=27573 --timeout=15
```

Record the connection types, the route used, both connect times, both RTT summaries, and the reconnect outcome. Require exit `0`, `HOST PASS sessions=2`, and `CLIENT PASS sessions=2 samples=10`. The router mapping itself still needs real-network verification. The optional Steam app 480 check can wait until the ENet result is recorded. Close Job 22 when the owner confirms the internet result is suitable for co-op playtesting.
