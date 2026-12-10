# Pelican Loader V3: native PC and mobile interfaces

**V30 native transport correction:** the shared four-argument request replaces
the obsolete Yuna-specific packet; active previews use measured native launch
geometry. 151 controlled tests pass and a bounded real practice AUTO test
observed two launches from two attempts. [Release details and limits](FF3_V30_NATIVE_TRANSPORT.md).

**V29:** MOD/TRUST replaces SAFE/MOD/TRUST; Legacy previews correct their final
interception without relaxing endpoint checks; accepted requests receive passive
launch receipts; MISS and BAD THROW annotate the latest automatic attempt.
[Changes, tests and remaining server verification](FF3_V29_AUTOTHROW_FIX.md).

**Published on main: FF3 V29 independent engine and automation.** PRs #2 and #3 are merged. See [FF3_FORMULA.md](FF3_FORMULA.md) for the legacy calculation, built-in practice AUTO and automatic type selection, and [FF3_INDEPENDENT.md](FF3_INDEPENDENT.md) for architecture, controls and live evidence. Stop/reexecute any running V26 controller to acquire the new release. The current suite passes 137 tests and compiles all 23 release chunks plus both embedded runners. This file otherwise records the original platform migration; its V26/V13 payload and test counts below are historical. The current manifest is authoritative for active immutable pins.

All four active routes now select immutable module payload
`86c90f8ddff1872e485d3b4a1a8ff8c25e44c40d`. That payload contains the migrated
FF3 V26.22 Auto QB, V13 practice controller and Threshold V1 modules. Their
gameplay versions and algorithms remain unchanged. The prior route sources were
checked against their pins and matched the repository baseline before editing.

The final loader manifest pins that payload, including Threshold's resume helper
and selected submodules. It does not depend on mutable release branches for game
modules. Original `v13`, `threshold-v1`, and FF3/diagnostic/helper tags remain
preserved. Current standalone diagnostic/helper documentation selects maintained
source where the new interface is wanted; the focused LOS trace also documents
its explicitly historical loadstring.

Review branch entry, before merge:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ScriptGoer/pelican-loader/native-pc-mobile/loader.lua"))({
    LoaderRef = "native-pc-mobile",
    UI = {Platform = "Auto", Scale = 1, Persist = true},
})
```

For the competitive profile use the same options with
`native-pc-mobile/competitive.lua`. `LoaderRef` carries the selected review
loader through reload and supported Threshold continuation. The ordinary `main`
entry acquires the migration when merged. Nothing in this change rewrites old
tags or silently replaces the public main branch.

Implemented across all interface-bearing modules: shared device detection,
desktop sizing, mouse hover/drag/resize, keyboard fold/copy/reload actions,
responsive scrolling, touch controls, safe bounds, separate platform window
preferences, and UI-aware cleanup acknowledgement. FF3 now has distinct STOP
and RELOAD controls. Desktop execution of the touch jump helper returns a clean
not-applicable controller. World projections retain their coordinate systems.

Local verification completed with official hash-verified Luau 0.749 on Windows:

- 81 controlled behavior tests passed, with zero leaked listeners at completion.
- 19 release Lua files and both embedded farm runners compiled successfully.
- Shared UI runtime analyzer: zero errors and zero warnings.
- Generated runtime copies, inline manifest and all release checksums verified.
- Both platform modes tested at seven viewport sizes and three scale settings.
- Actual active-module startup/cleanup checked without live movement or spending.
- Reload cancellation, failed cleanup/retry, storage corruption/write failures,
  no-op write readback, input focus, overlapping windows and queued continuation
  were exercised against deterministic Roblox service doubles.

The Windows/Linux CI workflow repeats compilation, behavioral tests, route pin
checks and checksum checks with verified compiler archives. A configured
workflow is not itself evidence of a successful hosted CI run.

Remaining device validation: real Roblox rendering, physical mobile safe areas,
on-screen keyboard behavior, executor-specific reflection/clipboard/file/queue
capabilities, and gameplay performance. Tests use no live client input,
purchases, gameplay requests or real network access. See
[platform support](PLATFORM_SUPPORT.md) for architecture, configuration and test
commands.
