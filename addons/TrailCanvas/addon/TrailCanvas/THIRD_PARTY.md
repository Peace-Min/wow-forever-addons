# Third party notices

The combined distribution is GPL-3.0-or-later (LICENSE). Original TrailCanvas code and geometric artwork retain their MIT permission in LICENSE-MIT; that permission does not relicense the bundled SPF engine as MIT.

## Embedded Shortest Path Forever walking subset

Upstream: https://github.com/cjber/shortest-path-forever . Pinned release: 1.53.2. Nav source client: 1.60.1.71309. Original authors and contributors retain their copyrights.

Vendor/SPFWalking contains byte-identical upstream Nav, RoadCells, RoadEdges, IdleSpawns, SpellTargets, PathCeiling, PathGrid, Path, PathJobs, Band and Floor sources, plus the original LICENSE and THIRD_PARTY.md. MANIFEST.json records original SHA256s and load order. Retain these notices. Upstream notices include Polestar by Fitz (GPL-3.0-or-later) for road inputs and adapted search scheduling, CMaNGOS data, TrinityCore tooling and client-derived navigation data; Blizzard's EULA applies to original client files.

Changes: build wrappers bind the original sources to a private namespace and lexical Nav table. At checked Path.lua anchors the generated runtime adds strict endpoint checks, checked local surface connections and guarded fallback handling; Core/TerrainPath.lua replaces private Grid.smooth with refined-grid tracing and consecutive-edge validation, retaining bends instead of string-pulled shortcuts. Core/GridFallback.lua adds bounded A* over original directed Nav neighbours with surface-aware clearance, cancellation and separate resource limits. Its normalized choice score differs from upstream costs. Original vendor files are not edited. The beta.20 strict-only candidate was not released. In beta.21, Core/OriginalFallback.lua additionally calls byte-identical upstream PathCeiling/PathGrid/Path/PathJobs with an isolated Nav copy and namespace when checked routing fails, as explicitly requested by the user. Original results retain separate provenance and are not advertised as clearance-verified. See wiki/qa-fallback and the historical wiki/qa-audit reports. TrailCanvas supplies coordinate conversion, a roads-only 1.5 off-road choice preference, NPC height-band/floor observations, persistence, cancellation and editable-route application. No upstream UI, art, journey planner, transport tables, addon registration or external service is loaded. No installed SPF addon is needed; no NPC threat avoidance is included.

Core/Main.lua contains the generated runtime. The matching TrailCanvas-0.1.0-beta.21-source.zip supplies the preferred modular source, vendor import/build/package scripts, tests and wiki. Rebuild with npm ci --ignore-scripts and npm run build; normal builds do not need SPF installed or a download. tools/vendor-spf.cjs is a maintainer import step only.

## Other integrations
World map art and standard interface backgrounds are referenced from the game and are not redistributed.
The arrow, destination and editing-handle textures in Media are original geometric artwork under this project's MIT license. Rebuild them using tools/make-icons.cjs in the source project.
Blizzard game assets and APIs remain the property of Blizzard Entertainment.

Optional OpenMap compatibility calls its public API without copying its implementation or shipping it.
Integration contract: installed OpenMap/API.lua major 1 / version 5 and a guarded read-only internal own-canvas adapter.
Shortest Path Forever is not a dependency. TomTom is an optional runtime integration through its documented manual Crazy Arrow APIs. TomTom's renderer and assets remain in the separately installed TomTom addon; none of its code or data is bundled.

Fengari and luaparse are development-only tools, pinned in package-lock.json. They are excluded from the addon ZIP.
The visual design prototypes use a user-provided screenshot; that screenshot is excluded from this distribution.
