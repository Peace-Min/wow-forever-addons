# 0.1.0-beta.21

- Follow the user's explicit original-result fallback policy. After a checked route refusal or limit, call the unmodified upstream API once in an isolated namespace and retain its native result/cost, with original-fallback provenance. Return explicit no-route status if neither engine has a path; never fabricate a straight connector.
- Preserve requested goals across snapping, recalculation and repeated Questie/way input. Cancel both schedulers and suppress duplicate/stale results. Preserve z/jump/depth/depthCut and source cost; mark manual edits separately.
- Do not draw, select or project a native jump as a walking gap. Stop lookahead at its departure and resume on actual arrival at a following walking segment. Unknown nonwalking ETA and same-XY layer limitations remain explicit.
- Add global public-pipeline differential evidence, original API contract tests, independent review fixes F-08/F-09, real coroutine combat/cancellation checks and saved-route/jump regressions. See wiki/qa-fallback. Actual client traversal/rendering/FPS remains unverified.

# 0.1.0-beta.20 — unreleased / NO-GO

- Add a complete compressed-data and grid/height inventory, deterministic regional samples, Lua 5.1 host, independent small-graph oracle, clearance counterexamples, failure-preserving suite collection and hash-bound QA evidence.
- Retain pending corpse imports when ghost coordinates are missing; cancel them on newer user intent. Add checked local connections, bounded fine-grid fallback and explicit search-limit diagnostics.
- Fix dry-clearance bypass in the candidate smoother/fallback. Do not interpret baseline-returned geometry as certified traversal. Original vendor sources remain byte-identical.
- Existing Stormwind/long-route expectations still fail; a Moonglade route-shape expectation and a permissive Zephras boundary fixture also fail. The candidate is not installed or released. See wiki/qa-audit/Report.md and the independent review; an evidence-audit approval is not a product pass.

# 0.1.0-beta.19

- Fix a false offmesh refusal at layered city endpoints. For unknown heights only, recheck the selected refined surface in the same grid cell using the original directed clearEnd check. Preserve known heights, strict connector checks and refined terrain bends.
- Record last request coordinates and up to five local engine failures with endpoint/terrain-link/exception stage details; ignore cancelled callbacks. Diagnostics retain these after later successes.
- Distinguish endpoint refusal, missing terrain and actual engine error on the map. Clear queued automatic work on failure so it cannot overwrite the reported reason with a second request.
- Add Stormwind short/trade/cathedral/gate paths, exact-cell/known-height rejection and bounded failure history regressions. The screenshot's exact request was not saved; actual client traversal remains unverified. Combat policy is unchanged.

# 0.1.0-beta.18

- Draw only the remaining route from the current nearest projection on world map and minimap. Keep original geometry/history and reversible movement; show the full path while editing or paused, hide it on arrival, and exclude hidden segments from hit tests.
- Accept TomTom corpse markers only while dead, defer until ghost/graveyard position and safe import state, then plan using the existing route pipeline. Consume only the accepted transport marker; preserve the previous route and guiding state in SavedVariables, restore on resurrection, and retain any newly selected user goal.
- Add an independent native setting for corpse integration. TomTom corpse waypoints must be enabled; instances/unknown terrain are not fabricated.
- Cover clipping, backward movement, editing, arrival, event ownership, revival, cancellation, settings and the installed TomTom corpse module. Actual client rendering and ghost traversal remain unverified.

# 0.1.0-beta.17

- Fix false unreachable in Moonglade: allow exact baked same-XY downward links up to five yards. Keep rejecting missing links, uphill costed links, larger falls and nonlocal jumps; preserve the refined terrain polyline and endpoint checks.
- Limit identical failures on the same route to one chat notice per ten seconds. A different reason or new route is reported immediately. No automatic unreachable retry loop was reproduced.
- Add real Moonglade Nav regression, bounded-descent rejection and failure notification/retry tests. Saved diagnostics were older than the screenshot; the exact screenshot request and actual client traversal remain unverified.

# 0.1.0-beta.16

- Remove the arrow popup menu and its action list. Right click directly recomputes a road/terrain route from the current player to the same destination; left click still deletes and dragging never triggers a click action.
- Use the same behavior in compact/card fallback. Keep detailed options in the native AddOns settings and /tc settings. /tc recalculate and the old /tc menu alias recalculate directly.
- Verify same-goal/current-origin requests, prior-job cancellation, stale-result rejection, combat guards and click/drag behavior. Actual client UI remains unverified.

# 0.1.0-beta.15

- Register native AddOns settings with automatic roads/minimap/Questie/way toggles; synchronize /tc settings and CLI preferences.
- Update private walking inputs to SPF 1.53.2, Nav client 71309, and include floor-band observation. Keep original source hashes and document checked build-time strict-terrain adaptations.
- Preserve refined-grid terrain bends rather than string-pulled chords; refuse unchecked connectors and links. Pending/failed automatic paths no longer display an unverified straight line or steering arrow.
- Replace the 20-yard origin displacement rejection with result-corridor acceptance and up to two current-position replans. Raise route capacity to 8192 without truncation.
- Add settings, movement, long-route and obstacle-detour regression tests. Actual client rendering and the user's exact terrain scene remain unverified.

# 0.1.0-beta.14

- Automatically queue embedded roads-preferred routing for new map, keyboard, Questie and TomTom /way /tomtomway destinations. Preserve manual edits and repeated goals; defer map-origin requests during combat. Keep /tc routing manual as an opt-out.
- Make arrow left click delete the active route and right click open its menu. Preserve dragging without accidental deletion, including compact/card fallback click behavior.
- Add auto-routing, stale-response, combat queue, click/drag and installed TomTom alias regression coverage. Real client rendering remains unverified.

# 0.1.0-beta.13

- Preserve full recommended-route geometry while showing only the destination and a single hovered or actively dragged edit handle. Select the nearest dense handle instead of the first match.
- Show remaining time below the TomTom arrow, compact/card guidance and map destination. Estimate from full remaining path plus off-route recovery distance, divided by actual current GetUnitSpeed; show a stopped/unknown status when appropriate.
- Verify dense 200-point rendering, drag cleanup, speed changes, recovery time, ETA formatting, pause and output anchors. Real client rendering remains unverified.

# 0.1.0-beta.12

- Embed SPF 1.50.4 walking engine, terrain and roads in a private namespace; no installed SPF addon or external planner API is required.
- Keep explicit recommendations, default two-point creation, editable polylines, undo and existing OpenMap/TomTom integration. Prefer roads with a 1.5 off-road choice cost.
- Track floor observations without treating UnitPosition z=0 as real height. Preserve frame-sliced work, cancellation and combat deferral. Reject distant snapped endpoints without adding unchecked connectors.
- Ship GPL-3.0-or-later notices, unmodified upstream sources and hashes, existing MIT permission and corresponding source archive.
- Verify 78 mock behavior tests, 16 real-data engine tests and 1500 geometry cases. Actual client rendering/performance remain unverified. Updates retain the stable /reload entry point.

# 0.1.0-beta.11

- Use OpenMap's actual own-view canvas during combat, via a guarded read-only compatibility adapter, instead of projecting onto its hidden stale native canvas.
- Move the route overlay to an independent UIParent layer at a fixed high level, anchored/clipped to the map viewport; hide it when the map closes.
- Avoid combat-time layer level changes. Record the selected canvas in diagnostics.
- Verify 78 mocked tests including own-canvas transforms, hidden native canvas, pan/zoom and map visibility transitions; real combat rendering remains unverified.

# 0.1.0-beta.10

- Replace checkpoint/arrival progression with nearest projection over the entire edited polyline and forward arc-length lookahead. Bends are editing handles only.
- Reserve arrival for the final destination; show remaining path length without next-waypoint labels.
- Consume TomTom/way-origin coordinate commands through public events, independently toggleable with /tc way on|off. Leave TomTom's parser and unrelated destinations intact.
- Verify 76 tests including the installed TomTom parser for comma and map-qualified input. Actual client results remain unverified.

# 0.1.0-beta.9

- Fix false recovery guidance after missing a corner's small arrival radius: reacquire the earliest nearby later corridor only when the current segment is clearly off-route.
- Keep sequential progress at crossings and retain recovery guidance for genuine departures.
- Add off-route exit hysteresis and follow-state diagnostics without changing route geometry.
- Verify 68 mocked behavior tests. Actual client movement after the patch remains unverified.

# 0.1.0-beta.8

- Add an explicit Recommended route action using optional SPF PlanRoute results only; no independent terrain classifier.
- Preserve existing paths on unsupported transport legs, missing geometry, errors, stale replies or oversized results. Keep returned bends intact, up to 512 points.
- Remove blanket combat blocking from manual map destinations, line edits and destination/undo/redo keys; keep native waypoint write deferral and SPF's combat refusal.
- Add native projection fallback, plain-vector coordinate handling and projection failure diagnostics.
- Verify 62 mocked tests. Real combat map rendering and SPF engine integration remain unverified.

# 0.1.0-beta.7

- Add a TrailCanvas-owned input overlay to the controlled TomTom arrow without replacing TomTom click/drag scripts.
- Add right-click route delete, pause/resume, map, save, position lock and reset actions; expose /tc menu.
- Support left-drag positioning with per-character relative position persistence and scale-aware restoration.
- Return the original TomTom anchor on normal release and avoid repositioning after foreign takeover.
- Verify 53 mocked tests; real pointer interaction and menu rendering remain unverified.

# 0.1.0-beta.6

- Subscribe to TomTom public waypoint callbacks for Questie-origin goals; keep Questie code and personal bindings unchanged.
- Convert accepted goals into editable straight routes and consume only the Questie transport UID to avoid persistent duplicate pins and resumed direct guidance.
- Preserve manual bends on same-goal reselection; ignore foreign sources, replayed saved targets, invalid or removed goals, combat and active edits.
- Add bridge toggle and diagnostics. Verify 48 mocked tests; real tracker input and integration rendering remain unverified.

# 0.1.0-beta.5

- Use the actual installed TomTom Crazy Arrow via its documented manual-control APIs by default.
- Hide the TrailCanvas card while TomTom renders the edited route's next bend or off-route recovery point, with heading and distance only.
- Restore TomTom control on pause, arrival, route removal or logout without adding/deleting TomTom waypoints or changing its preferences.
- Respect an arrow already controlled by another addon. Offer a background-free fallback and explicit detailed-card mode.
- Add guide mode selection and diagnostics. Verify 38 mocked behavior tests; live integration rendering is unverified.

# 0.1.0-beta.4

- Fix native waypoint position decoding: the Forever client returns plain position.x/y fields without GetXY().
- Require waypoint read/clear APIs before acquiring ownership.
- Correct mock API return types and cover publish, foreign ownership and restoration with plain structures.
- Reset the current session's persisted error list on initialization. Verified 33 behavior tests.

# 0.1.0-beta.3

- Bundle runtime modules into the existing Core/Main.lua path so old cached TOCs can execute updated Lua without discovering added Lua files.
- Add /tc reload and an explicit reload button; persist the route and refuse reload requests during combat.
- Print the running version after UI initialization.
- Verify 31 tests including standalone entry loading and saved route/settings restoration.
- Use /reload as the normal update application flow. No in-game file downloader or remote code loader.

# 0.1.0-beta.2

- Add eight keyboard actions to the game's Key Bindings UI without overwriting existing keys.
- Add /tc settings and a map toolbar settings button for the destination modifier and mouse button.
- Support Ctrl, Alt, Shift or Ctrl+Alt with left, right or either mouse button; preserve character settings.
- Replace the enlarged minimap arrow with original 256px artwork, plus antialiased destination and editing handles.
- Verify 29 mocked behavior tests, bindings payloads and three RGBA textures; actual client rendering remains unverified.

# 0.1.0-beta.1

- Create one straight route from the current character position to a Ctrl-clicked destination.
- Drag a route segment directly to create and move a bend. The captured origin is not editable.
- Undo/redo, remove intermediate points, save/load named routes, and persist active routes.
- Project the same edited world-space polyline onto the world map and minimap.
- Follow ordered segments using an in-game user waypoint, with a separate on-screen arrow.
- Add optional OpenMap stitched-map cursor and projection adapters, without requiring OpenMap.
- Add local diagnostics and guard native waypoint ownership, combat edits and unavailable coordinates.
