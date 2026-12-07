# TrailCanvas

2026-12-07 user override: when checked routing cannot produce a route, use the unmodified original SPF API result as fallback. Preserve the original returned geometry and label provenance as original-fallback; never advertise it as clearance-verified. This explicitly supersedes the earlier hard refusal policy for original returned routes. Keep invalid/no-data/cancelled replies distinct; never fabricate a straight line when both engines return no path. Re-run the global audit and independent review under this changed acceptance policy before installation.

2026-12-06 global audit override: beta.20 is an unreleased NO-GO candidate. Keep the failed Stormwind/long-route regressions and honest differential statuses; do not install or advertise a functional pass based on evidence-audit approval. Read wiki/qa-audit/Report.md, Cases.md, evidence/manifest.json and the independently authored Review.md before further routing work. Dry-to-dry clearance must never be bypassed through unconditional water=true. The baseline geometry is not physical ground truth.

2026-12-06 beta.19 override: unknown-height endpoints may be rechecked on the selected refined surface ONLY in the exact same grid cell, through original clearEnd validation. Never override known z or allow unchecked connectors. Keep bounded local failure diagnostics. See wiki/City-Endpoints.md.

2026-12-06 beta.18 override: world map/minimap show only remaining geometry from the nearest projection; this is reversible display clipping, never destructive point deletion or required waypoint progress. Show full route while paused/editing. Accept TomTom corpse=true markers only when dead, wait for ghost/graveyard position, and retain/restore the previous route and guidance after resurrection unless the user chose a new goal. Keep corpse integration independently configurable.

2026-12-06 beta.16 override: no arrow popup menus. Left click deletes; right click directly requests a new terrain route from the current player to the same goal. Preserve drag suppression, cancellation and settings access. Old /tc menu is a compatibility alias for recalculation.

2026-12-06 beta.15 override: register native addon options; pin SPF 1.53.2 / Nav 71309 with Band/floor observation. Keep original vendor hashes and document the checked build-time Path adaptation plus TerrainPath refined-grid adapter. Preserve terrain bends; no unchecked connectors or fake straight-line fallback for failed automatic routes. Accept movement along the result corridor, replan twice when away, and support up to 8192 points. See wiki/Terrain-and-Settings.md.

2026-12-06 user override: new CLI/map destinations automatically request the embedded roads-preferred route by default. Defer until out of combat; preserve edited/repeated goals and cancel stale jobs. /tc routing manual restores opt-in behavior. Arrow left click deletes the route, right click opens the menu; dragging must not delete. This supersedes older explicit-recommendation-only instructions below.

Build the approved WoW Forever addon: destination-only Ctrl-click; origin is current player position; initial route is exactly two points; edit the line itself; minimap and native in-game waypoint consume that same edited polyline. Never add automatic terrain routing or a required dependency on another navigation addon.

User-authorized exception on 2026-11-29: provide an explicit Recommended action calling the optional SPF PlanRoute API and using its returned walking polyline. Do not add our own mountain/collision classifier or automatically overwrite manual edits. Keep manual straight-line creation as the default. Allow manual map input during combat when accessible coordinates exist; keep native waypoint writes deferred and respect SPF's own combat refusal.

Clarification on 2026-11-29: bends are editing handles, NOT mandatory waypoints. Follow the nearest location on the entire polyline with arc-length lookahead. Do not require control-point arrival or visited-point progress. Only the final destination has an arrival condition. Intercept TomTom/way-origin destinations via its callbacks, without taking unrelated addon destinations or replacing TomTom's command parser.

User-authorized exception: embed the GPL-3.0-or-later SPF 1.50.4 walking engine and terrain/road data privately, with original sources, hashes, notices and GPL combined distribution. No installed SPF dependency; explicit recommendation only. Do not add independent terrain verification or mandatory bend arrivals.

Keep pure geometry/model separate from WoW adapters and frames. Use Lua 5.1-compatible syntax. No automation of player movement, combat or quest acceptance. Do not ship client map art. Project wiki lives in `wiki/` alongside source and QA evidence.

The user explicitly prohibited computer-use tools on 2026-11-29. Do not use GUI automation or substitute another input technology. Perform local source, model, packaging and installation checks; mark actual client UI/rendering checks unverified.

Run `npm test`, `npm run check`, and `tools/package.ps1` before releasing a build. Distinguish mock tests from actual in-game checks. Record unresolved integration failures rather than labelling them passed. Installation targets only this addon's folder; do not edit unrelated addon files or overwrite personal SavedVariables.

Updates must target /reload, without routine reconnects. Keep Core/Main.lua as the stable generated runtime entry so previously cached TOCs also execute the new code. Edit src/Main.lua or individual source modules and run npm run build; never edit the generated bundle. Do not claim engine caches or brand-new addon discovery can be controlled by Lua. No in-game downloader or remote code execution.
