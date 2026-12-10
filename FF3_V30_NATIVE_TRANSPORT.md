# V30: independent QB using the current native throw contract

V29's main-game report recorded two requests in TRUST that left the football
held. This was not a risk-profile refusal: the planner had already authorized
release. The active code still encoded an obsolete Yuna-specific origin and
fifth argument. Its tests explicitly asserted those historical bytes, so they
could not detect incompatibility with the current game.

## Corrected request and launch model

Read-only inspection of the equipped practice football's native LocalScript
found the normal four-argument request: Clicked, current head position, a distant
aim point, and power. The shared packet constructor now uses that contract for
both contexts. Readiness still respects their different game-state policies;
serialization does not invent a difference between main and practice.

Adapter Send, main release and manual-away all unpack the explicit four-argument
count. A missing/invalid head or stale launch pose cannot dispatch. Main validates
the packet before reserving a request, so a preflight rejection is not labeled
an ambiguous network failure. The only remote used remains the equipped
football's existing Handle.RemoteEvent. No hooks, source inspection or Yuna
startup are part of the active controller.

Two measured native flights support the launch position
`Head + 5 * unit(velocity)`. Active owned previews now solve that geometry. At a
candidate flight time t, with predicted target T, head H and gravity g:

```
W = T - H + (0, g*t*t/2, 0)
direction = unit(W)
power = (length(W) - 5) / t
origin = H + direction*5
velocity = direction*power
```

The bounded Power/Angle root searches retain their existing limits and endpoint
checks. Native geometry rejects degenerate sub-offset and unreachable requests.
Configured X/Y leads, the Legacy directional type/conditional-height rules and
main coverage-driven type selection are retained. Raw historical arithmetic and
its fixtures remain available for auditing; it no longer dictates the active
launch geometry. No catch-lead tuning was inferred from a miss.

Launch receipts are sampled before planner/state-discovery gates, so a replaced
state container cannot prevent observation of an already submitted ball. Local
API acceptance, exact-part launch evidence, and observed catches remain separate.
One attempt per continuous possession and no ambiguous automatic retries remain.

## Preserved controls and behavior

- Automatic receiver/type selection, main team/field/LOS/motion checks, pass
  plans, coverage grading, conditional Fit/Jump decisions and manual-input priority.
- MOD/TRUST only, default MOD, with legacy SAFE preferences mapped to MOD.
- PgUp hides/restores the GUI; F8 copies the report; main F6 reloads the loader.
- MISS and BAD THROW record user feedback separately from physical observations.
- Validated local settings, confirmed teardown and replacement ownership.
- Yuna is optional and its functions/settings are not integration dependencies.

## Verification and limits

151 controlled tests pass, including an independent native-contract acceptor,
both contexts, exact argument count, head provenance, zero-dispatch rejection,
native interception geometry, numerical sweeps, both platform layouts and
existing lifecycle/feedback checks. All 23 release chunks and both embedded
farm runners compile. Build checks reject the obsolete shifted/five-argument
transport returning to active controller bodies. Generated blocks and release
checksums are synchronized.

Authorized current practice-client evidence:

- Corrected four-argument Bullet and Dime requests both launched the exact
  previously held Handle. Horizontal velocities matched the commanded values.
- Spatial fits of those two flights supported the five-stud velocity-direction
  launch offset. Inferred gravity was about 28.49 and 28.00. Replicated vertical
  velocity was stale; origin fitting used spatial trajectories rather than
  assuming local send time equaled server launch time.
- A native-model 120-stud, power-75 controlled shot crossed its intended plane
  about 0.607 studs below the predicted point. This bounds that trial, not all
  receiver movement or catch windows.
- The final bounded built-in AUTO test replenished via normal B input and
  observed two automatic launches from two attempts at about 94.89 studs/second.
  AUTO was paused and the test listeners were removed after completion.

The current full main-match route still needs an observed legal QB possession
to verify end-to-end server acceptance there. The packet is shared and no longer
contains the demonstrated main/practice discrepancy; practice success does not
by itself verify every main-game readiness rule. No catch-rate, physical mobile
timing or updated-Yuna coexistence guarantee is made.

A pre-existing auxiliary limitation remains: retained pending-request state can
suppress some movement-guide/reactive/comeback work after the first request.
Scheduled automatic attempts still rearm by possession epoch. It was not the
held-ball cause and is outside this targeted transport/geometry correction.
