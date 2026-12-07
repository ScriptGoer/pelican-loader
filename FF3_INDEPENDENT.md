# FF3 V27: independent Pelican engine

Review branch entry before merge: load `ff3-independent-v27/loader.lua` from this repository with `{LoaderRef = "ff3-independent-v27"}`. Normal `main` loadstrings acquire the rewrite only after merge. This follow-on change is based on the native PC/mobile migration.

Pelican now owns its interception solver, lead settings, target reservation,
replicated-state adapter and practice controller. Yuna is optional. The active
live and practice routes do not enumerate connections, inspect constants or
upvalues, hook functions, replace getters, read Yuna's settings or launch Yuna.
The competitive entry uses the same independent live engine with its existing
league profile.

The active module payload is immutable commit
`c06fe49091fb3720e0478aa6d8e5d78bf3d3a9ab`. The maintained `games/ff3/live.lua`
compatibility entry also delegates to the independent controller; historical
wrapper implementations remain available only in their older release snapshots.

The supplied readable attachment was inspected locally for the historical
launch convention and request shape. Its source, UI library, credentials and
other features are not included in the repository. The new solver implements
projectile interception directly; it does not execute the attachment.

`games/ff3/ballistics.lua` is the pure numerical engine. It solves constant
horizontal receiver movement, explicit ping and along-route/vertical leads,
football gravity 28, bounded power 1–95, and the historical launch offsets.
It solves pitch-dependent launch height together with flight time. It rejects
unreachable, nonfinite, degenerate or inconsistent results instead of clamping
an impossible trajectory into a reported success. Power mode chooses the early
ballistic branch. Angle mode obtains an allowed integer power and resolves a
consistent interception with that power. Exact historical Yuna output is not a
compatibility requirement.

`games/ff3/adapter.lua` owns all settings. Default leads are Bullet `(3,0)`,
Fit `(6,8)`, Dime `(3,7.1)`, Dive `(6,7.1)`, Jump `(0,9)`. These are starting
parameters from the supplied historical configuration, not calibrated catch
windows. Vertical lead is applied explicitly in all route directions.
Auto QB retains its receiver eligibility, AFK/team checks, LOS/field gates,
coverage grading, SAFE/MOD/TRUST, pass plans, conditional Jump/Fit decisions,
observed-takeoff timing and history. It now solves those candidates itself.

Use the existing loader with optional owned settings:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ScriptGoer/pelican-loader/main/loader.lua"))({
    FF3 = {
        Engine = {Power = 95, Angle = 45, ManualType = "Power", Persist = true},
        Leads = {Bullet = {X = 3, Y = 0}, Fit = {X = 6, Y = 8}},
    },
})
```

The live panel has CALC, Power, Angle, LEAD mode, Lead X and Lead Y controls.
Changes invalidate prepared candidates and save to executor-local
`pelican_ff3_engine_v1.json` with readback verification. Explicit loader values
override saved values. Invalid/corrupt settings are ignored or rejected without
acquiring another script's settings. Arming, purchases, tokens, URLs and source
code are never loaded from this file. `Persist=false` uses memory only.

The independent practice interface offers receiver selection, a mode selector,
Power/Angle settings, trajectory previews and explicit THROW/F5. It supports
other observed player characters and bounded `workspace.npcwr` receiver models.
It never automatically throws. The live and practice request conventions are
kept distinct, including the practice request's literal false fifth argument.
Each continuous observed possession gets at most one attempted request; an
ambiguous transport failure is retained without retry.

Live readiness requires an observed StringValue `Status` and BoolValue
`Throwable` under the same game container, followed by `InPlay`/true. A bounded
container scan checks ReplicatedStorage and Workspace; missing, replaced,
ambiguous or capped state cannot authorize release. An exact known binding can
be supplied as `FF3.Engine.StatePath = {"ReplicatedStorage", "KnownContainer"}`
(or a Workspace path). There is no universe/name fallback or guessed remote.
Transport uses only the equipped Tool's existing Handle.RemoteEvent.

Manual mouse/touch/controller input pauses planning briefly. The equipped
tool's Activated event and observed Throw animation give a manual throw
priority, reserve that possession, and prevent Pelican from adding a second
automatic attempt. Pelican does not change Yuna's options. Two independent
automatic throwers cannot coordinate without a shared API; enable one owner for
automatic release. A rewritten Yuna can still affect shared client input or
remotes even though Pelican no longer depends on its internal layout.

Passive compatibility diagnostic:

```lua
local probe = loadstring(game:HttpGet("https://raw.githubusercontent.com/ScriptGoer/pelican-loader/main/diagnostics/ff3_engine_probe.lua"))({Duration = 3})
-- After sampling: probe.GetReport()
```

This probe only observes the local state path, status/throwable values and
equipped-ball path. It adds no GUI, sends no requests, invokes no tool/input,
reads no Yuna source and changes no settings. It disconnects after the bounded
duration. A zero-duration invocation samples once for controlled tests. Its
retained report is `getgenv().PELICAN_FF3_ENGINE_PROBE_REPORT`.

Local validation: 105 tests pass, including a 90-scenario physics sweep (80
modeled interceptions within 0.001 studs, 10 controlled rejections), actual live
planner previews without any Yuna instance/reflection APIs, explicit practice
transport, state rebinding/ambiguity/caps, manual-input priority, persistence,
cleanup and passive probing. All 22 release chunks and both embedded farm
runners compile. Engine code is generated identically into the live, practice
and passive-probe entry points; build checks reject stale copies.

The Roblox MCP was not exposed in the implementation session, so no live game
probe or throw was run while the user was playing. Current server acceptance,
the actual state binding, catch behavior, real-client timing and coexistence
with updated Yuna remain unverified. Those are distinct from local numerical
and lifecycle correctness. The read-only probe is the first live validation
step when the connection is available.
