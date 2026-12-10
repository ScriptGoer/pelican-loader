# FF3 V28: legacy formula and built-in practice automation

**Current V30:** active previews use the measured native launch geometry and
native request contract. [Transport/geometry correction and verification](FF3_V30_NATIVE_TRANSPORT.md).
The old offsets and packet conventions below describe the historical reference.

**V29 supersedes active Legacy output:** raw reference arithmetic is retained,
while live/practice previews reconcile the same lead/launch convention with a
consistent final interception. [Current correction, risk choices, feedback and
launch-verification limits](FF3_V29_AUTOTHROW_FIX.md). The V28 notes below describe
the original independent formula migration.

The default independent engine now uses `Formula = "Legacy"`: a clean arithmetic
implementation of the native calculation that pre-V27 Pelican called through
Yuna. It does not load Yuna or inspect its current internals. The pre-rewrite
repository did not contain that final solver; the supplied local readable
attachment provided the mathematical reference. Only numerical regression
fixtures are distributed, not the attachment, its library, or its credentials.

The legacy path preserves gravity 28, the initial three-stud launch displacement,
five-stud predicted-direction displacement, `2*sin(pitch)` launch height,
low-branch power calculation, ceil/clamp angle-to-power convention, fifteen
movement/ping prediction iterations, along-route lead and the conditional
vertical lead. Running-away is the original 3D direction dot product above 0.7;
Jump applies vertical lead even when that condition is false. Bullet/Fit force
95 power. Angle and Power retain their distinct native calculation order.

The low ballistic angle uses
`atan((p^2 - sqrt(p^4 - g*(g*r^2 + 2*h*p^2))) / (g*r))`.
Angle-derived power uses
`ceil(sqrt(g*r^2 / (2*cos(a)^2*(r*tan(a)-h))))`, bounded to 1..95.
These are the old equations, not a distance-based replacement.

Legacy output can have a nonzero endpoint residual. It is retained in numerical
diagnostics, and main-game release still passes the existing strict arrival,
field, coverage, possession and manual-input gates. Nonfinite, degenerate,
unreachable intermediate calculations and out-of-bounds flight times are
rejected. No compatibility claim is made for the old SmartPass/AntiOOB feature
set, current server catches, or an updated Yuna build. The owned engine does not
enable those unrelated source features.

The V27 simultaneous interception method remains available as
`FF3.Engine.Formula = "Coupled"`. It solves pitch-dependent launch position and
moving-target interception consistently, applying the configured Y lead in all
directions. Formula, power, angle, leads and practice mode/arc are validated and
saved in the existing local engine settings file. Explicit engine options win
over saved values. Reports include `FORMULA=Legacy` or `FORMULA=Coupled`.

## Practice controls

The repository practice controller now contains its own AUTO toggle. Automatic
release starts off and is never restored from disk. Click AUTO ON to arm it.
`TYPE: Auto` selects the throw type using the historical native rule:

| Receiver velocity dot QB-to-receiver direction | Low Arc | High Arc |
| --- | --- | --- |
| Greater than 0.97 | Fit | Dive |
| Greater than 0.80 through 0.97 | Jump | Dime |
| Otherwise, including stationary receivers | Bullet | Bullet |

This uses the original 3D root positions and velocity. Arc selects the style;
the independent Angle/Power setting still determines its trajectory, as in the
source. Fixed Bullet, Dime, Fit, Jump and Dive choices remain available. F5 and
THROW perform a manual pass using the current type selection.

Practice AUTO checks at most 64 receiver actors and solves at most six candidates
per decision. Any other observed receiver actor within 12 studs counts as
coverage by default, regardless of team. The selected modeled trajectory must
also avoid projected actors along its path and at arrival. These are practice
geometry rules, not the main planner's team, pursuit or field policies. Player
characters and bounded `workspace.npcwr` models are supported; IncludeBots=false
restricts automatic candidates and coverage actors to human players.

Each new observed equipped football waits 1.2 seconds by default. Typing, lost
window focus and manual mouse/touch/controller input pause automatic release.
Tool activation or a native Throw animation reserves that possession for the
manual throw. One attempted request is allowed per continuous observed
possession; an ambiguous transport failure stops and cleans up. No football
spawning, automatic pickup or remote retries are added. STOP, teleport,
reexecution, external panel destruction and runtime errors clean up listeners.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ScriptGoer/pelican-loader/main/loader.lua", true))({
    FF3 = {
        Engine = {Formula = "Legacy", Persist = true},
        Practice = {AutoStart = false, ReadyDelay = 1.2, CoverageRadius = 12, IncludeBots = true},
    },
})
```

V28 is published on main. Reexecute the loader to replace any running V26
instance; the old `WAIT_YUNA_SOURCE_PROFILE` status identifies the old controller.
Main-game Auto QB automatically compares SoftBullet, QuickBullet, Bullet, Fit,
Dime and enabled conditional Jump variants. Its coverage-driven selection
policies are retained; it does not switch to practice's directional rule or
automatically select Dive.

## Verification

126 controlled tests pass on desktop/mobile service doubles, including built-in
automatic release, typing/focus/manual priority, coverage opening, one-request
deduplication, reequip, reexecution, ambiguous-error teardown and persistence
without arming restoration. All 23 release chunks and both embedded farm runners
compile. Generated core/planner/UI copies and release hashes are checked.

284 numerical golden cases match the historical calculation to 0.000001 across
all five throw types, Angle/Power, correction on/off, three ranges and five route
velocities. Maximum measured field difference was approximately 1.1e-11. Sixteen
additional cases encounter unstable intermediate legacy calculations and are
rejected instead of fabricating a result. The Coupled engine's original physics
sweep remains: 80 modeled interceptions within 0.001 studs and 10 controlled
rejections out of 90 scenarios.

The earlier live practice test established an actual manual ball launch and six
accepted session-AUTO requests, and the user reported that automation worked.
That session helper kept a fixed selected type and used the Coupled solver.
These observations do not prove V28 Legacy behavior or main-game acceptance;
current repository-client results are recorded in the independent-engine guide.
