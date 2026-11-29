# WoW Forever addon workshop

This repository manages independent custom addons under addons/NAME. Read README.md,
docs/Workflow.md, docs/Environment.md, docs/QA.md and the addon's own AGENTS.md first.
Use Korean for user-facing explanations and addon strings when appropriate.

## Workflow

1. Inspect local source/API/version and saved diagnostics. State what is observed vs inferred.
2. Write the intended behavior and acceptance criteria before implementation. Prototype when requested.
3. Separate pure models from WoW APIs, coordinate adapters and frames. Use Lua 5.1 syntax.
4. Run meaningful model/mock tests, pinned real-data engine tests, static checks and packaging.
5. Update addon wiki, changelog, known limits and QA evidence. Never label mocks as in-client QA.
6. Install only the selected custom addon after authorization; back up and verify hashes.

No computer-use/GUI automation. Do not make actual game testing the user's required job.
No automation of player movement, combat, quest acceptance or remote-code download/execution.
Prefer existing stable entry paths so normal code updates work with /reload. Brand-new folders,
TOC-discovered files or cached resources may require a client rescan; do not promise Lua controls that.

## Local state and public source

Use config/local.json (ignored) or WOW_FOREVER_CONFIG, never hardcode personal account paths.
For character-dependent WoW answers, run npm run character -- status before reasoning.
Snapshots are last-saved state, not live state; /fcc collects in memory, /reload/logout flushes.
Missing/failed sections do not prove an item or quest absent. Bank data has its own capture time.
Read installed QuestieDB through npm run qdb; do not publish its data or personal snapshots.

Commit sources, reproducible inputs with permission, synthetic fixtures and sanitized evidence.
Exclude WTF, SavedVariables, character exports, local config, screenshots, machine paths,
tokens, backups, node_modules and generated releases. Run npm run check before pushing.
Pin and hash vendored dependencies, preserve licenses and document changes. Each addon has
its own license; root MIT does not relicense TrailCanvas/SPF GPL code or data.

## Commands

npm ci; npm run doctor; npm run verify
pwsh -File tools/package.ps1 -Addon TrailCanvas
pwsh -File tools/install.ps1 -Addon TrailCanvas
npm run new:addon -- ExampleAddon

Never edit generated TrailCanvas Core/Main.lua directly. Its build verifies byte-identical
SPF sources and wraps them privately. Bend handles never mean mandatory arrival waypoints.
Preserve existing addon behavior when performing repository/workflow maintenance.
