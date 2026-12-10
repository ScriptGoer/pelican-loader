# Desktop and mobile support

FF3 V30 uses a [Pelican-owned engine](FF3_INDEPENDENT.md) in the shared desktop/mobile interface. The active practice controller has built-in AUTO and automatic or fixed throw types on both platforms. [Formula and automation](FF3_FORMULA.md). The preserved V13 wrapper references in the original audit below are historical.

Pelican Loader V3 uses the same game modules and lifecycle on PC and mobile.
The shared interface runtime lives in `shared/platform.lua`. `tools/build.py`
embeds an identical copy in each standalone UI entry point, avoiding an extra
network request or an unversioned UI dependency. Edit the canonical runtime and
run the generator; `--check` rejects stale embedded copies and manifest drift.

Detection first uses Roblox's platform API when accessible: Windows, macOS and
Linux select Desktop; iOS and Android select Mobile. Restricted clients fall
back to `PreferredInput`, then keyboard/mouse capabilities. Touch availability
alone never turns a recognized PC into a phone. Input capability changes update
the view. The device and preferred input appear separately in UI reports.
Roblox API references: [input detection](https://create.roblox.com/docs/reference/engine/classes/UserInputService)
and [safe insets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets).

Desktop panels have readable text, two-column controls when space permits,
mouse hover, wheel scrolling, title dragging, resize grips, and cascading window
placement. Clicking a title brings that window forward. Short panels fit their
contents; long panels scroll. Mobile uses one column of primary controls with
44-pixel heights and compact pairs within feature cards, plus touch scrolling,
title dragging, and folding. Viewport changes and orientation
changes clamp windows to available bounds. UI scaling leaves projected field
guides, picked-control outlines, and navigator world indicators in their
original coordinate systems.

| Control | Behavior |
|---|---|
| Right Shift | Fold/unfold the currently enabled Pelican interfaces |
| Click/tap title | Fold/unfold that interface |
| Drag title | Move the panel; touch dragging tracks the initiating finger |
| Desktop `+` grip | Resize the panel |
| F8 in Auto QB, Threshold menu, or loader report | Copy the current report |
| F6 in Auto QB | Request the existing loader's controlled reload |

Shortcuts ignore processed input and focused text boxes, including Roblox chat.
Button activation retains existing `Activated` handlers; no executor signal
replay or synthetic game input is added. Perk START remains an explicit action
with its existing visible budget and server acknowledgement requirements.

Optional loader configuration:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ScriptGoer/pelican-loader/main/loader.lua"))({
    UI = {Platform = "Auto", Scale = 1.0, Persist = true},
})
```

`Platform` accepts `Auto`, `Desktop`, or `Mobile`; overrides support controlled
testing or personal preference. `Scale` accepts 0.75–1.5. `Persist=false` disables
UI preference reads/writes. Invalid options fail before module initialization.
The touch jump helper uses actual touch/device detection, independently of a
UI override: on PC it returns a stopped, clean `NOT_APPLICABLE_DESKTOP`
controller without acquiring UI resources or waiting for a jump button.

Window positions, dimensions and fold state are stored by interface and platform
in executor-local `pelican_ui_v1.json`, with readback verification after writes. Missing file APIs use memory; malformed
or oversized data is ignored; write errors retain the current usable interface
and appear in reports. Only UI geometry is saved here. Feature selection,
spending authorization, credentials and gameplay settings keep their existing
owners. Scale and platform overrides are loader options; reload retains them
and Threshold continuation includes their validated values.

UI listeners belong to their owning ScreenGui and disconnect on destruction.
Reexecution still requires positive controller cleanup. The loader creates its
replacement UI only after prior session teardown, and no longer destroys an
existing UI merely because it has the same name. Reload and Threshold
continuation carry `LoaderRef` (default `main`), so review builds can stay on
their selected loader branch. Module sources remain pinned by the manifest.
No script, URL or perk selection is accepted from UI preference storage.

Architecture and release audit:

| Entry/module | Migration |
|---|---|
| `loader.lua`, `manifest.lua` | V3 platform context, validated UI options, native report view, generated identical manifest |
| `competitive.lua` | Shares loader options, ownership and chosen LoaderRef |
| `games/ff3/auto_qb.lua` | Desktop-expanded controls, native panel, copy/reload keys; game algorithms unchanged |
| `games/ff3/practice.lua`, `live.lua` | Shared interface; preserved practice and legacy controller contracts |
| `games/ff3/mobile_jump.lua` | Mobile-only geometry change with clean PC skip and native helper UI |
| `games/threshold/init.lua` | Responsive feature menu; shared context reaches every selected feature |
| `farm.lua` and embedded Eli/Scrow runners | Shared interface, inherited runtime, existing continuation/cleanup owners |
| `navigator.lua` | Native status/navigation controls; projected world markers remain unscaled |
| Both rollers | Native budget/status/START panels; no automatic spending on construction |
| `resume.lua` | Validated UI options and selected loader ref survive queued continuation |
| GUI/LOS/stats diagnostics | Shared native interface, existing standalone behavior |
| Chat uploader | Headless; no touch UI dependency and no platform-specific change required |

The original public loader selected three different releases. Migration must
update all four route entries together; changing only current source would
leave practice and Threshold on their old implementations. Historical tags
remain historical and do not acquire this interface retroactively. Diagnostic
and touch-helper instructions select the maintained source for the new UI.

Verification commands (Python 3.13 and Luau 0.749):

```text
python tools/build.py
python tools/build.py --check
python tools/test.py
```

`tools/test.py` accepts `--luau` and `--compile` executable paths. It compiles all
release chunks plus both embedded runners, then runs actual shared UI, actual
Auto QB/practice/farm/navigator/roller initialization, actual Threshold menu initialization,
and loader lifecycle code against deterministic service doubles. Desktop and
mobile geometry cover 1920×1080, 1280×720, 800×600, 390×844, 844×390, 320×568,
and 240×180 at three scales. Tests check input focus, touch ownership, resize,
persistence, malformed storage, cleanup/reexecution and route selection.
GitHub Actions runs the same checks on Windows and Linux with hash-verified
Luau archives. Local checks do not establish a remote CI result.

These tests send no network requests, live input, purchases or gameplay
requests. Native Roblox rendering, real phone safe-area/keyboard behavior,
executor-specific file/clipboard/teleport support, and gameplay performance
still require controlled device validation. Gamepad/console/VR-specific layouts
are outside this desktop/mobile migration. UI support does not add missing
executor reflection, signal or remote capabilities; those existing game-module
dependencies remain required.
