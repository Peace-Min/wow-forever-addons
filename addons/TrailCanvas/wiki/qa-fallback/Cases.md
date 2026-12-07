# 시험 사례 목록

판정 원문은 [cases.json](evidence/cases.json), 지역별 입력·결과는 [regions.csv](evidence/regions.csv), suite 종료 코드와 sentinel은 [suites.json](evidence/suites.json)에 있다. FAIL을 숨기거나 거절을 경로 생성 성공으로 세지 않는다.

| 시험 | 판정 | 사례 |
|---|---|---|
| run-001 | PASS | destination creates exactly one straight line |
| run-002 | PASS | origin is immutable under direct drag |
| run-003 | PASS | cancelled edit restores route without history entry |
| run-004 | PASS | history includes destination and route metadata |
| run-005 | PASS | malformed saved routes are rejected |
| run-006 | PASS | history is bounded and endpoints cannot be deleted |
| run-007 | PASS | polyline lookahead crosses bends without checkpoint arrival |
| run-008 | PASS | off-route guidance returns to the edited line |
| run-009 | PASS | arrival and duplicate points are safe |
| run-010 | PASS | minimap clipping stays inside its circular boundary |
| run-011 | PASS | north-up and rotating minimap use the same world geometry |
| run-012 | PASS | coordinate conversion round trips and honors OpenMap stitching |
| run-013 | PASS | new profiles enable automatic roads by default and preserve explicit manual mode |
| run-014 | PASS | all addon modules initialize without runtime errors |
| run-015 | PASS | OpenMap Ctrl-click sets destination from current player position |
| run-016 | PASS | line drag updates geometry and minimap without automatic replanning |
| run-017 | PASS | OpenMap pan and zoom affect only projection, never saved geometry |
| run-018 | PASS | combat map destination and drawing work while native waypoint writes are deferred |
| run-019 | PASS | another user waypoint is never overwritten by ongoing guidance |
| run-020 | PASS | owned waypoint restores the prior marker, including after combat |
| run-021 | PASS | saved routes and active routes are independent deep copies |
| run-022 | PASS | fallback works without OpenMap and cross-continent targets are refused |
| run-023 | PASS | unavailable APIs do not fabricate a valid position or marker |
| run-024 | PASS | closing the map cancels an edit and restores guidance |
| run-025 | PASS | unsupported waypoint maps refuse writes even after fallback |
| run-026 | PASS | clearing the route updates toolbar and undo remains available |
| run-027 | PASS | logout records diagnostics and restores cancelled drag |
| run-028 | PASS | destination modifier and mouse button settings are honored and preserved |
| run-029 | PASS | keyboard actions set the cursor destination, undo, redo and respect combat |
| run-030 | PASS | settings buttons cycle persistent choices without changing keyboard bindings |
| run-031 | PASS | stable entry loads every feature without a new TOC or sidecar Lua discovery |
| run-032 | PASS | reload persists the route and refuses to interrupt combat |
| run-033 | PASS | plain waypoint position without GetXY supports publish, ownership and restore |
| run-034 | PASS | missing waypoint read API disables ownership instead of writing blindly |
| run-035 | PASS | TomTom renders the route bearing and distance without a card or extra waypoints |
| run-036 | PASS | TomTom off-route distance matches the recovery point, and pause restores its own arrow |
| run-037 | PASS | busy TomTom is not stolen and compact fallback has no card background |
| run-038 | PASS | foreign replacement of the TomTom callback is not released by TrailCanvas |
| run-039 | PASS | no TomTom dependency is required, and the detailed card remains opt-in |
| run-040 | PASS | Questie subscribes once, without changing another addon API |
| run-041 | PASS | Questie goal becomes a two-point route after event delivery, consuming only its transport UID |
| run-042 | PASS | reselecting the same quest preserves hand-edited bends and resumes its route |
| run-043 | PASS | latest quest click wins, and changing goals is one undoable route replacement |
| run-044 | PASS | TomTom saved-waypoint replay never creates a new route |
| run-045 | PASS | foreign sources, malformed coordinates and removed pending UIDs do not change a route |
| run-046 | PASS | combat, active line edits and cross-continent goals leave the existing route untouched |
| run-047 | PASS | disabled bridge leaves Questie and TomTom behavior intact |
| run-048 | PASS | consumed quest goals cannot resume as old direct targets when guidance stops |
| run-049 | PASS | TomTom replacement unregisters old listeners and missing APIs remain optional |
| run-050 | PASS | TomTom input overlay enables right menu and left dragging without replacing native scripts |
| run-051 | PASS | arrow position is restored across acquisitions and respects UI scale |
| run-052 | PASS | arrow position lock and combat prevent dragging |
| run-053 | PASS | arrow left click deletes only the active route and undo recovers it |
| run-054 | PASS | arrow click actions respect combat and do not create popup menus |
| run-055 | PASS | recommendation only calls PlanRoute and preserves the route until a complete walking answer |
| run-056 | PASS | missing walk geometry or transport legs never replace the existing route |
| run-057 | PASS | original fallback provenance survives route application and undo-redo |
| run-058 | PASS | original snapped path stays intact and recalculation retains the requested goal |
| run-059 | PASS | repeated Questie and way destinations retain edited snapped routes |
| run-060 | PASS | embedded conversion retains height, jump and depth even at identical XY |
| run-061 | PASS | original XY order preserves distinct sub-centimeter points and depth cuts |
| run-062 | PASS | editing original jump routes invalidates current cost and preserves undo provenance |
| run-063 | PASS | native jump gaps stop lookahead and are never projected as walking segments |
| run-064 | PASS | consecutive jumps and a terminal marker never create a walking chord |
| run-065 | PASS | failed route does not retry each frame and duplicate notices are limited to ten seconds |
| run-066 | PASS | manual edits invalidate pending recommendations without reapplying their route |
| run-067 | PASS | new destination cancels older work and stale replies cannot replace the latest route |
| run-068 | PASS | unavailable embedded API, unknown version, loading refusal and exceptions preserve the current route |
| run-069 | PASS | long or discontinuous recommendations are rejected rather than shortened through terrain |
| run-070 | PASS | combat allows direct map editing while SPF requests and native waypoint writes stay deferred |
| run-071 | PASS | OpenMap projection failure falls back to available native coordinates without deleting the route |
| run-072 | PASS | unavailable combat player coordinates refuse new origins and plain vectors are supported |
| run-073 | PASS | missing a corner arrival circle does not demand returning to an old segment |
| run-074 | PASS | rejoining a later route section catches up while staying on the current crossing never skips |
| run-075 | PASS | ambiguous later corridors choose the earliest unfinished one |
| run-076 | PASS | true departures keep recovery guidance and boundary jitter does not flicker |
| run-077 | PASS | true departures recover to the closest polyline part |
| run-078 | PASS | runtime catches up on the displayed path and stores recovery evidence in diagnostics |
| run-079 | PASS | adding collinear edit handles does not add navigation obligations |
| run-080 | PASS | being on any part of the line never requires returning to a prior handle |
| run-081 | PASS | only the final destination has an arrival condition |
| run-082 | PASS | crossing ties preserve local direction without tracking visited control points |
| run-083 | PASS | real installed TomTom way parser accepts comma coordinates and feeds TrailCanvas |
| run-084 | PASS | way source supports zone-qualified input through the original parser |
| run-085 | PASS | way repeats preserve edited geometry and can be disabled independently of Questie |
| run-086 | PASS | way replay and unrelated TomTom sources are not consumed |
| run-087 | PASS | combat uses OpenMap own canvas rather than the hidden, stale native canvas |
| run-088 | PASS | detached route overlay hides when the world map closes and returns when it opens |
| run-089 | PASS | dense recommended paths show only a destination until hovering without removing route geometry |
| run-090 | PASS | active edit handles stay visible during dragging and disappear after deleting the route |
| run-091 | PASS | ETA uses full polyline distance and current movement speed including movement bonuses |
| run-092 | PASS | ETA handles unknown speed, invalid distance, hour formatting and arrival |
| run-093 | PASS | TomTom and compact fallback show live ETA below distance and clear it when paused |
| run-094 | PASS | map destination ETA is anchored below the single goal and hides when guidance is paused |
| run-095 | PASS | map destinations request roads once by default and manual mode remains available |
| run-096 | PASS | TomTom command goals queue roads with title and map metadata and repeated goals preserve edits |
| run-097 | PASS | combat defers auto calculation and edits or deletion invalidate queued and late results |
| run-098 | PASS | left arrow click deletes, right click recalculates, and drag release never deletes |
| run-099 | PASS | compact guidance follows the same left-delete right-recalculate contract |
| run-100 | PASS | installed tomtomway alias accepts map ID and Korean title and automatically plans roads |
| run-101 | PASS | native addon settings register once and automatic routing toggles persist and cancel pending work |
| run-102 | PASS | walking far along a calculated route no longer rejects the answer at twenty yards |
| run-103 | PASS | moving away restarts from the current location at most twice without overwriting edits |
| run-104 | PASS | long detailed routes preserve over 512 points and uncalculated routes never masquerade as terrain paths |
| run-105 | PASS | right click replans from current position to the same goal and cancels older work |
| run-106 | PASS | world and minimap hide passed segments without modifying the route or adding progress obligations |
| run-107 | PASS | corpse event waits for the ghost graveyard position, plans there and restores the previous route on resurrection |
| run-108 | PASS | corpse option and alive state leave TomTom markers alone, while combat defers a valid ghost marker |
| run-109 | PASS | resurrection preserves a manually selected new goal and persisted corpse recovery restores a paused route |
| run-110 | PASS | restoring a route interrupted during calculation queues a fresh job rather than leaving it pending forever |
| run-111 | PASS | installed TomTom corpse module supplies its real marker and relinquishes it safely after revival |
| run-112 | PASS | failed map goal distinguishes endpoint refusal, missing terrain and real engine exceptions |
| run-113 | PASS | corpse markers survive missing ghost position and map conversion, then import exactly once |
| run-114 | PASS | waiting corpse import is invalidated by removal, revival, settings, a new user goal and explicit deletion |
| run-115 | PASS | 8192 point capacity accepts complete geometry and rejects 8193 without truncation |
| run-116 | PASS | world and minimap neither draw nor select native jump gaps |
| run-117 | PASS | saved original route retains provenance, requested goal and native point metadata |
| routing-001 | PASS | private embedded data preserves external SPF globals and contains all three navigation maps |
| routing-002 | PASS | checked-or-original real route: Gadgetzan to eastern road |
| routing-003 | PASS | checked-or-original real route: Crossroads |
| routing-004 | PASS | checked-or-original real route: Stormwind |
| routing-005 | PASS | checked-or-original real route: Stormwind trade to cathedral |
| routing-006 | PASS | checked-or-original real route: Stormwind gate to cathedral |
| routing-007 | PASS | checked-or-original real route: Ironforge |
| routing-008 | PASS | original fallback preserves raw API geometry and isolated decoder state |
| routing-009 | PASS | unknown endpoint height reuses only the selected surface in the exact same cell |
| routing-010 | PASS | real original fallback pauses during combat and releases its cancelled coroutine |
| routing-011 | PASS | strict grid adapter preserves a U-shaped obstacle detour and rejects an unchecked jump |
| routing-012 | PASS | verified short same-cell descent is allowed but reverse, large and absent links fail closed |
| routing-013 | PASS | Moonglade route reaches its destination under checked-or-original policy |
| routing-014 | PASS | long inter-zone terrain route computes without the old point limit |
| routing-015 | PASS | real decoded route converts to editable world geometry without changing the points |
| routing-016 | PASS | unknown navigation map reports nodata rather than a fabricated straight line |
| routing-017 | PASS | cancelled real walking search never delivers an answer |
| routing-018 | PASS | search yields through combat and resumes only after the registered combat-end event |
| routing-019 | PASS | mid-search combat and cancellation resume no stale result and release the coroutine |
| routing-020 | PASS | floor sampling uses lazy terrain decoding without the client placeholder height |
| routing-021 | PASS | known single floor is observed, saved and restored with an exact positive height |
| routing-022 | PASS | roads-only preference profile uses baked road data without NPC threat or transport modules |
| routing-023 | PASS | embedded recommendation runs end to end with SPF absent and remains undoable and editable |
| routing-024 | PASS | adapter does not pass the placeholder character z to the terrain engine |
| routing-025 | PASS | adapter cancellation stops a native terrain request before its callback |
| routing-026 | PASS | missing game decompression support refuses recommendation and preserves the existing path |
| routing-027 | PASS | new embedded requests are refused during combat without changing the route |
| routing-028 | PASS | failed requests retain bounded local history with endpoint cause and cancellation suppresses stale failure |
| routing-029 | PASS | malformed goal and callback input is refused without starting work |
| original-fallback-001 | PASS | checked success never initializes original engine |
| original-fallback-002 | PASS | original result survives checked offmesh |
| original-fallback-003 | PASS | original result survives checked unreachable |
| original-fallback-004 | PASS | original result survives checked searchlimit |
| original-fallback-005 | PASS | original result survives checked error |
| original-fallback-006 | PASS | original geometry and snapped endpoints are not rewritten |
| original-fallback-007 | PASS | strict endpoint gap invokes original instead of silently extending the path |
| original-fallback-008 | PASS | both engines returning no path completes once with explicit no-route status |
| original-fallback-009 | PASS | nodata returns terminal status without pointless original retry |
| original-fallback-010 | PASS | outside returns terminal status without pointless original retry |
| original-fallback-011 | PASS | cancelled returns terminal status without pointless original retry |
| original-fallback-012 | PASS | cancellation before fallback prevents all late callbacks |
| original-fallback-013 | PASS | cancellation after fallback cancels both schedulers and ignores late original result |
| original-fallback-014 | PASS | late checked success and duplicate error cannot win after original phase began |
| original-fallback-015 | PASS | checked coroutine exception invokes original once |
| original-fallback-016 | PASS | original coroutine exception completes once and never invents a route |
| original-fallback-017 | PASS | original initialization exception is a terminal result |
| original-fallback-018 | PASS | malformed original payload is rejected without another retry |
| original-fallback-019 | PASS | original enqueue exception terminates the request |
| audit-contracts-001 | PASS | GRID-flat-walk |
| audit-contracts-002 | PASS | GRID-priced-dry-corner |
| audit-contracts-003 | PASS | GRID-unverified-connector |
| audit-contracts-004 | PASS | GRID-nonlocal-costed-link |
| audit-contracts-005 | PASS | GRID-same-cell-descent-5 |
| audit-contracts-006 | PASS | GRID-same-cell-descent-over-5 |
| audit-contracts-007 | PASS | GRID-same-cell-ascent |
| audit-contracts-008 | PASS | BAND-known-NPC-range-positive |
| audit-contracts-009 | PASS | BAND-out-of-range-does-not-invent-height |
| audit-contracts-010 | PASS | BAND-ambiguous-spawn-is-not-a-measurement |
| audit-contracts-011 | PASS | GEOMETRY-8192-point-follow-has-same-result-as-straight-route |
| audit-contracts-012 | PASS | LOCAL-PROOF-dry-positive |
| audit-contracts-013 | PASS | LOCAL-PROOF-cluster-node-zero |
| audit-contracts-014 | PASS | LOCAL-PROOF-missing-surface |
| audit-contracts-015 | PASS | LOCAL-PROOF-wet-surface |
| audit-contracts-016 | PASS | LOCAL-PROOF-known-height-outside-tolerance |
| audit-contracts-017 | PASS | LOCAL-PROOF-known-zero-preserved |
| audit-contracts-018 | PASS | LOCAL-PROOF-same-XY-disconnected-floors |
| audit-contracts-019 | PASS | LOCAL-PROOF-start-band-conflict |
| audit-contracts-020 | PASS | LOCAL-PROOF-goal-band-conflict |
| audit-contracts-021 | PASS | LOCAL-PROOF-wrong-target-node |
| audit-contracts-022 | PASS | LOCAL-PROOF-bare-not-success |
| audit-contracts-023 | PASS | LOCAL-PROOF-blocked-segment |
| audit-contracts-024 | PASS | LOCAL-PROOF-two-cell-span-refused |
| audit-contracts-025 | PASS | LOCAL-PROOF-outside-map |
| audit-contracts-026 | PASS | LOCAL-PROOF-exception-propagates-as-error-not-fallback |
| audit-fallback-001 | PASS | GRID-ASTAR-U-obstacle-detour-never-invents-a-chord |
| audit-fallback-002 | PASS | GRID-ASTAR-disconnected-is-unreachable-not-searchlimit |
| audit-fallback-003 | PASS | GRID-ASTAR-cap-expanded |
| audit-fallback-004 | PASS | GRID-ASTAR-cap-discovered |
| audit-fallback-005 | PASS | GRID-ASTAR-cap-points |
| audit-fallback-006 | PASS | GRID-ASTAR-exact-expansion-boundary-finishes-or-explicitly-limits |
| audit-fallback-007 | PASS | GRID-ASTAR-cancel-at-checkpoint-never-delivers-a-partial-route |
| audit-fallback-008 | PASS | GRID-ASTAR-known-zero-band-and-height-constraints-are-not-overridden |
| audit-fallback-009 | PASS | GRID-ASTAR-rejected-endpoint-connector-does-not-fall-back-to-centres |
| audit-fallback-010 | PASS | GRID-ASTAR-decode-exception-is-not-an-unreachable-success |
| audit-fallback-011 | PASS | GRID-ASTAR-missing-map-and-outside-coordinate-refuse-honestly |
| audit-fallback-012 | PASS | GRID-ASTAR-water-directional-entry-cost-and-waterwalking |
| audit-fallback-013 | PASS | GRID-ASTAR-road-preference-selects-the-cheaper-weighted-path |
| audit-fallback-014 | PASS | GRID-ASTAR-priced-WALK-flag-true |
| audit-fallback-015 | PASS | GRID-ASTAR-priced-WALK-flag-false |
| audit-fallback-016 | PASS | GRID-ASTAR-short-verified-drop-boundary-is-five-yards |
| audit-fallback-017 | PASS | GRID-ASTAR-independent-Dijkstra-01 |
| audit-fallback-018 | PASS | GRID-ASTAR-independent-Dijkstra-02 |
| audit-fallback-019 | PASS | GRID-ASTAR-independent-Dijkstra-03 |
| audit-fallback-020 | PASS | GRID-ASTAR-independent-Dijkstra-04 |
| audit-fallback-021 | PASS | GRID-ASTAR-independent-Dijkstra-05 |
| audit-fallback-022 | PASS | GRID-ASTAR-independent-Dijkstra-06 |
| audit-fallback-023 | PASS | GRID-ASTAR-independent-Dijkstra-07 |
| audit-fallback-024 | PASS | GRID-ASTAR-independent-Dijkstra-08 |
| audit-fallback-025 | PASS | GRID-ASTAR-independent-Dijkstra-09 |
| audit-fallback-026 | PASS | GRID-ASTAR-independent-Dijkstra-10 |
| audit-fallback-027 | PASS | GRID-ASTAR-independent-Dijkstra-11 |
| audit-fallback-028 | PASS | GRID-ASTAR-independent-Dijkstra-12 |
| audit-fallback-029 | PASS | GRID-ASTAR-independent-Dijkstra-13 |
| audit-fallback-030 | PASS | GRID-ASTAR-independent-Dijkstra-14 |
| audit-fallback-031 | PASS | GRID-ASTAR-independent-Dijkstra-15 |
| audit-fallback-032 | PASS | GRID-ASTAR-independent-Dijkstra-16 |
| audit-fallback-033 | PASS | GRID-ASTAR-independent-Dijkstra-17 |
| audit-fallback-034 | PASS | GRID-ASTAR-independent-Dijkstra-18 |
| audit-fallback-035 | PASS | GRID-ASTAR-independent-Dijkstra-19 |
| audit-fallback-036 | PASS | GRID-ASTAR-independent-Dijkstra-20 |
| audit-fallback-037 | PASS | GRID-ASTAR-independent-Dijkstra-21 |
| audit-fallback-038 | PASS | GRID-ASTAR-independent-Dijkstra-22 |
| audit-fallback-039 | PASS | GRID-ASTAR-independent-Dijkstra-23 |
| audit-fallback-040 | PASS | GRID-ASTAR-independent-Dijkstra-24 |
| audit-fallback-041 | PASS | GRID-ASTAR-independent-Dijkstra-25 |
| audit-fallback-042 | PASS | GRID-ASTAR-independent-Dijkstra-26 |
| audit-fallback-043 | PASS | GRID-ASTAR-independent-Dijkstra-27 |
| audit-fallback-044 | PASS | GRID-ASTAR-independent-Dijkstra-28 |
| audit-fallback-045 | PASS | GRID-ASTAR-independent-Dijkstra-29 |
| audit-fallback-046 | PASS | GRID-ASTAR-independent-Dijkstra-30 |
| audit-fallback-047 | PASS | GRID-ASTAR-independent-Dijkstra-31 |
| audit-fallback-048 | PASS | GRID-ASTAR-independent-Dijkstra-32 |
| audit-fallback-049 | PASS | GRID-ASTAR-independent-Dijkstra-33 |
| audit-fallback-050 | PASS | GRID-ASTAR-independent-Dijkstra-34 |
| audit-fallback-051 | PASS | GRID-ASTAR-independent-Dijkstra-35 |
| audit-fallback-052 | PASS | GRID-ASTAR-independent-Dijkstra-36 |
| audit-fallback-053 | PASS | GRID-ASTAR-independent-Dijkstra-37 |
| audit-fallback-054 | PASS | GRID-ASTAR-independent-Dijkstra-38 |
| audit-fallback-055 | PASS | GRID-ASTAR-independent-Dijkstra-39 |
| audit-fallback-056 | PASS | GRID-ASTAR-independent-Dijkstra-40 |
| audit-fallback-057 | PASS | GRID-ASTAR-independent-Dijkstra-41 |
| audit-fallback-058 | PASS | GRID-ASTAR-independent-Dijkstra-42 |
| audit-fallback-059 | PASS | GRID-ASTAR-independent-Dijkstra-43 |
| audit-fallback-060 | PASS | GRID-ASTAR-independent-Dijkstra-44 |
| audit-fallback-061 | PASS | GRID-ASTAR-independent-Dijkstra-45 |
| audit-fallback-062 | PASS | GRID-ASTAR-independent-Dijkstra-46 |
| audit-fallback-063 | PASS | GRID-ASTAR-independent-Dijkstra-47 |
| audit-fallback-064 | PASS | GRID-ASTAR-independent-Dijkstra-48 |
| audit-fallback-065 | PASS | GRID-ASTAR-independent-Dijkstra-49 |
| audit-fallback-066 | PASS | GRID-ASTAR-independent-Dijkstra-50 |
| audit-clearance-001 | PASS | ORIGINAL-CLEARANCE-table-dry-refusal-is-not-water-bypassed |
| audit-clearance-002 | PASS | ORIGINAL-CLEARANCE-table-unblocked-positive |
| audit-clearance-003 | PASS | ORIGINAL-CLEARANCE-wet-dry-refusal-is-not-water-bypassed |
| audit-clearance-004 | PASS | ORIGINAL-CLEARANCE-wet-unblocked-positive |
| audit-clearance-005 | PASS | ORIGINAL-CLEARANCE-planes-dry-refusal-is-not-water-bypassed |
| audit-clearance-006 | PASS | ORIGINAL-CLEARANCE-planes-unblocked-positive |
| audit-clearance-007 | PASS | ORIGINAL-CLEARANCE-actual-water-surface-uses-swim-cost |
| audit-clearance-008 | PASS | ORIGINAL-CLEARANCE-centre-only-chord-preserves-centre-detour |
| audit-clearance-009 | PASS | ORIGINAL-CLEARANCE-directed-reverse-does-not-invent-a-step |
| audit-terrain-001 | PASS | NO-DATA-map--1 |
| audit-terrain-002 | PASS | NO-DATA-map-2 |
| audit-terrain-003 | PASS | NO-DATA-map-13 |
| audit-terrain-004 | PASS | NO-DATA-map-30 |
| audit-terrain-005 | PASS | NO-DATA-map-33 |
| audit-terrain-006 | PASS | NO-DATA-map-34 |
| audit-terrain-007 | PASS | NO-DATA-map-36 |
| audit-terrain-008 | PASS | NO-DATA-map-43 |
| audit-terrain-009 | PASS | NO-DATA-map-47 |
| audit-terrain-010 | PASS | NO-DATA-map-48 |
| audit-terrain-011 | PASS | NO-DATA-map-70 |
| audit-terrain-012 | PASS | NO-DATA-map-90 |
| audit-terrain-013 | PASS | NO-DATA-map-109 |
| audit-terrain-014 | PASS | NO-DATA-map-129 |
| audit-terrain-015 | PASS | NO-DATA-map-189 |
| audit-terrain-016 | PASS | NO-DATA-map-209 |
| audit-terrain-017 | PASS | NO-DATA-map-229 |
| audit-terrain-018 | PASS | NO-DATA-map-230 |
| audit-terrain-019 | PASS | NO-DATA-map-249 |
| audit-terrain-020 | PASS | NO-DATA-map-269 |
| audit-terrain-021 | PASS | NO-DATA-map-289 |
| audit-terrain-022 | PASS | NO-DATA-map-309 |
| audit-terrain-023 | PASS | NO-DATA-map-329 |
| audit-terrain-024 | PASS | NO-DATA-map-349 |
| audit-terrain-025 | PASS | NO-DATA-map-369 |
| audit-terrain-026 | PASS | NO-DATA-map-389 |
| audit-terrain-027 | PASS | NO-DATA-map-409 |
| audit-terrain-028 | PASS | NO-DATA-map-429 |
| audit-terrain-029 | PASS | NO-DATA-map-469 |
| audit-terrain-030 | PASS | NO-DATA-map-509 |
| audit-terrain-031 | PASS | NO-DATA-map-531 |
| audit-terrain-032 | PASS | NO-DATA-map-533 |
| audit-terrain-033 | PASS | NO-DATA-map-999999 |
| audit-terrain-034 | PASS | OUTSIDE-map-0 |
| audit-terrain-035 | PASS | WATER-map-0 |
| audit-terrain-036 | PASS | TILE-BOUNDARY-map-0 |
| audit-terrain-037 | PASS | OUTSIDE-map-1 |
| audit-terrain-038 | PASS | WATER-map-1 |
| audit-terrain-039 | PASS | TILE-BOUNDARY-map-1 |
| audit-terrain-040 | PASS | OUTSIDE-map-2991 |
| audit-terrain-041 | PASS | WATER-map-2991 |
| audit-terrain-042 | PASS | TILE-BOUNDARY-map-2991 |

## 지역 표본 50 × 6

| 지역 | map | LOCAL-FWD | LOCAL-REV | UNKNOWN-Z | OFFSET | REGION-FWD | REGION-REV |
|---|---|---|---|---|---|---|---|
| Durotar (1411) | 1 | PASS | ORIGINAL_FALLBACK | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Mulgore (1412) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| The Barrens (1413) | 1 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | PASS |
| Alterac Mountains (1416) | 0 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | ORIGINAL_FALLBACK |
| Arathi Highlands (1417) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Badlands (1418) | 0 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | ORIGINAL_FALLBACK |
| Blasted Lands (1419) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Tirisfal Glades (1420) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Silverpine Forest (1421) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Western Plaguelands (1422) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Eastern Plaguelands (1423) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Hillsbrad Foothills (1424) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| The Hinterlands (1425) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Dun Morogh (1426) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | PASS |
| Searing Gorge (1427) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Burning Steppes (1428) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Elwynn Forest (1429) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Deadwind Pass (1430) | 0 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | PASS |
| Duskwood (1431) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Loch Modan (1432) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Redridge Mountains (1433) | 0 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | ORIGINAL_FALLBACK |
| Stranglethorn Vale (1434) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Swamp of Sorrows (1435) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Westfall (1436) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Wetlands (1437) | 0 | PASS | PASS | PASS | PASS | PASS | PASS |
| Teldrassil (1438) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Darkshore (1439) | 1 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | OBSERVED_UNREACHABLE |
| Ashenvale (1440) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Thousand Needles (1441) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Stonetalon Mountains (1442) | 1 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | ORIGINAL_FALLBACK |
| Desolace (1443) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Feralas (1444) | 1 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Dustwallow Marsh (1445) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Tanaris (1446) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Azshara (1447) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Felwood (1448) | 1 | PASS | ORIGINAL_FALLBACK | PASS | PASS | OBSERVED_UNREACHABLE | ORIGINAL_FALLBACK |
| Un'Goro Crater (1449) | 1 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | PASS |
| Moonglade (1450) | 1 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Silithus (1451) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Winterspring (1452) | 1 | PASS | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK |
| Stormwind City (1453) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Orgrimmar (1454) | 1 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | ORIGINAL_FALLBACK |
| Ironforge (1455) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Thunder Bluff (1456) | 1 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | OBSERVED_UNREACHABLE |
| Darnassus (1457) | 1 | PASS | PASS | PASS | PASS | PASS | PASS |
| Undercity (1458) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Mount Hyjal (2482) | 1 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Zephras Isle (2521) | 2991 | PASS | PASS | PASS | PASS | PASS | PASS |
| Riverglades (2548) | 0 | PASS | PASS | PASS | PASS | ORIGINAL_FALLBACK | ORIGINAL_FALLBACK |
| Shen'dralas (2652) | 1 | PASS | PASS | PASS | PASS | OBSERVED_UNREACHABLE | ORIGINAL_FALLBACK |

Fuzz 1,500회(seed1201)와 비용 oracle50개(seed20261206)는 지역 표본300건과 별도 분모다. 모든 실제 좌표쌍, 모든 던전, 실클라이언트 충돌을 검증한 것이 아니다.
