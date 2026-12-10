# V29: MOD/TRUST, validated legacy predictions and throw feedback

Historical V29 notes. [V30](FF3_V30_NATIVE_TRANSPORT.md) replaces the legacy
transport with the observed native request and corrects the active launch model.

The supplied V28 report recorded one locally accepted automatic request while
SAFE was active, followed by a switch to MOD. Its final gate was
WAIT_EQUIPPED_BALL. The user reported that the automatic request left the ball in
their hands and that they later threw manually. A local API return therefore
did not establish a server-side launch. The same report contained repeated
ENGINE_ARRIVAL_AIMPOINT_MISMATCH rejections, independently of coverage settings.

## Risk controls

Only MOD and TRUST are selectable. MOD is the default. Old SAFE preferences and
explicit SAFE options migrate to MOD so existing configurations still start.
The risk button cycles MOD -> TRUST -> MOD on desktop and mobile. Existing MOD
and TRUST coverage policies remain; removing a profile does not skip possession,
active-play, field, manual-input or trajectory checks.

## Legacy numerical correction

The raw historical arithmetic remains in Ballistics.LegacySolve and its 284
golden fixtures. Active Formula=Legacy now uses LegacyValidated: it retains the
same mode selection, conditional Y lead, X lead, gravity and launch geometry,
then reconciles launch position, flight time and receiver prediction with the
owned interception solver. Angle mode still derives bounded integer power;
Bullet/Fit retain 95-power low-branch behavior. Reports expose correction counts
and raw residuals. Unreachable results are rejected. The existing strict main
endpoint tolerance is unchanged.

This fixes an integration mismatch: exact old numerical output could fail the
main planner's 0.05-stud endpoint test. Widening that test would have hidden an
inconsistent trajectory. No lead calibration, catch guarantee or automatic
retuning is inferred from the correction.

## Launch receipts

An accepted local call starts API_ACCEPTED_UNCONFIRMED. Passive samples can mark
AUTO_LAUNCH_OBSERVED only when the exact held Handle leaves the original
character into Workspace with nonzero flight speed within 1.5 seconds. A ball
still held at the deadline reports AUTO_REQUEST_NOT_LAUNCHED; BALL_STILL_HELD.
An unidentified disappearance remains unconfirmed. Manual input after the
request prevents that later launch from being attributed to AUTO. Ending a play
is recorded separately rather than overwriting the receipt. There are no
automatic retries, new remotes, spawned balls or synthetic manual activations.

These receipts distinguish transport failure from a planner refusing release.
The historical live packet has not been changed without observing the current
native football script. A request that remains held still requires current
server/native-protocol verification; numerical tests do not resolve that fact.

## Feedback buttons

MISS and BAD THROW are visible panel controls on both platforms. They annotate
the latest automatic attempt, including a retained attempt from this server
session after reload. With no automatic attempt they show NO AUTO THROW. Labels
persist under Payload.UserFeedback when local history is available, otherwise
they remain session-only. User feedback is separate from observed launch/catch
results and does not automatically modify leads or send a message/upload.

## Validation

137 controlled tests pass. New coverage includes profile migration and button
cycling on both platforms, corrected moving-target trajectories, all main
preview variants, exact-handle launch receipts, still-held detection, later
manual-input attribution, visible feedback controls and history annotations.
282 reachable historical reference cases resolve within 0.001 studs; two cases
are rejected under the consistent solver. The original 284 raw-output fixture
matches and the 90-scenario Coupled sweep remain tested.

An authorized read-only main-client comparison checked 20 current player/type
cases: the old output failed the strict endpoint test in 14 cases; the corrected
method produced 17 valid previews with maximum horizontal error about
0.00000769 studs and three controlled rejections, with zero runtime errors and
zero throw requests. This does not establish an accepted V29 server throw.
