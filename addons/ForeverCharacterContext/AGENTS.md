# ForeverCharacterContext

Follow ../../AGENTS.md. This addon records local snapshots only. Preserve capture failures,
section coverage and independent bank timestamps. /fcc does not flush SavedVariables.
Never upload snapshots or make missing data mean an empty inventory/quest list.
Use synthetic fixtures and never run a real SavedVariables file as Lua in external tools.
Run npm test and npm run check from the repository root. Version changes must update the
TOC and Context.lua VERSION together. License is MIT.
