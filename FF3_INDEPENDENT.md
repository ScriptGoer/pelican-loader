# FF3 V30: independent Pelican engine

**V30 supersedes the historical packet/launch conventions below.** Both contexts
use the observed native four-argument request and active previews solve the
measured head-plus-five-direction launch geometry. [Current behavior, tests and
remaining main-match verification](FF3_V30_NATIVE_TRANSPORT.md).

V29 introduced [the auto-throw correction](FF3_V29_AUTOTHROW_FIX.md)
for MOD/TRUST-only controls, validated Legacy output, launch receipts and restored
MISS / BAD THROW buttons. V28 numerical-output notes below are historical where
superseded. The current V30 suite passes 151 tests and compiles 23 release chunks.

V30 is published on `main`, building on merged PRs #2 and #3. Use the normal
`main/loader.lua` loadstring. Stop/reexecute an already-running V26 instance:
repository updates do not replace a controller already loaded in memory. The
review branch `ff3-independent-v27` remains available for history. This release
includes the native PC/mobile migration.

V28 adds the [legacy formula and built-in practice AUTO](FF3_FORMULA.md).
Pelican owns its interception solver, lead settings, target reservation,
replicated-state adapter and practice controller. Yuna is optional. The active
live and practice routes do not enumerate connections, inspect constants or
upvalues, hook functions, replace getters, read Yuna's settings or launch Yuna.
The competitive entry uses the same independent live engine with its existing
league profile.

The active module payload is immutable commit
`887c1b8add6424afa47c6ad156f779ad478b526a`. The maintained `games/ff3/live.lua`
compatibility entry also delegates to the independent controller; historical
wrapper implementations remain available only in their older release snapshots.

The supplied readable attachment was inspected locally for the historical
launch convention and request shape. Its source, UI library, credentials and
other features are not included in the repository. The new solver implements
projectile interception directly; it does not execute the attachment.

`games/ff3/ballistics.lua` is the pure numerical engine. Its default Legacy path
reimplements the old native equations, conditional Y lead and 15 prediction
iterations. The optional Coupled path solves constant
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
windows. Legacy keeps conditional vertical lead; Coupled applies it in every direction.
Auto QB retains its receiver eligibility, AFK/team checks, LOS/field gates,
coverage grading, SAFE/MOD/TRUST, pass plans, conditional Jump/Fit decisions,
observed-takeoff timing and history. It now solves those candidates itself.

Use the existing loader with optional owned settings:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ScriptGoer/pelican-loader/main/loader.lua", true))({
    FF3 = {
        Engine = {Formula = "Legacy", Power = 95, Angle = 45, ManualType = "Power", Persist = true},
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

The independent practice interface offers AUTO ON/OFF, automatic or fixed type,
Low Arc/High Arc, receiver selection, Power/Angle settings, previews and THROW/F5.
It supports observed player characters and bounded `workspace.npcwr` models.
Automatic release starts off, never persists arming, and permits one attempt per
fresh possession after input/coverage checks. [Rules and options](FF3_FORMULA.md).
The live and practice request conventions are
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

Local validation: 126 tests pass, including 284 historical-formula numerical
fixtures and a 90-scenario Coupled physics sweep (80
modeled interceptions within 0.001 studs, 10 controlled rejections), actual live
planner previews without any Yuna instance/reflection APIs, explicit practice
transport, state rebinding/ambiguity/caps, manual-input priority, persistence,
cleanup and passive probing. All 23 release chunks and both embedded farm
runners compile. Core code is generated identically into live, practice and
passive-probe entries; the practice planner is embedded in its standalone entry.
Build checks reject stale generated copies and release hashes.

Subsequent authorized Roblox MCP checks found the expected state and equipped
ball paths. A read-only main-client numerical run solved 34 real-position cases
without sending requests (maximum endpoint residual about 0.0000154 studs).
Practice testing observed an actual manual launch at speed 94.9 and a closest
sampled ball-to-target-head distance of 1.044 studs; a catch was not confirmed.
The temporary fixed-type Coupled AUTO helper recorded eight accepted requests,
skipped covered receivers, and was reported working by the user. Those results
predate V28's built-in automation and Legacy formula. Main-game end-to-end
acceptance, catches, physical mobile timing and updated-Yuna coexistence remain
unverified; local numerical and lifecycle checks do not establish them.

The actual built V28 practice entry was subsequently loaded in the authorized
desktop practice client. Its old session helper acknowledged clean teardown,
the new native panel reported no error, and all five Legacy types produced valid
read-only previews against two current players (10 solves, no requests). The
user's paused AUTO state was preserved. This verifies real-client initialization
and previews, not a V28 automatic throw, catch or main-game release.

After promotion, a main-client check identified its running controller as V26 at
`WAIT_YUNA_SOURCE_PROFILE`. An ordinary HTTP fetch also returned cached old code;
the same main URL with cache bypass returned the V28 loader and current immutable
pin. Published startup instructions, F6 reload, competitive startup and queued
Threshold continuation now bypass that loader cache. These checks fetched source
without executing a new controller or sending gameplay requests in the main match.
