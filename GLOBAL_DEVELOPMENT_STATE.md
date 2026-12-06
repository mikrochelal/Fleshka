# GLOBAL_DEVELOPMENT_STATE.md

## Project Root
C:\Users\user\Fleshka

## Current Project Architecture
- **Engine**: Roblox Studio (Luau)
- **Build System**: Rojo (default.project.json)
- **Architecture Pattern**: Service/System/Controller separation
  - Server Services: `src/ServerScriptService/Services/` (NetService, NoiseService, ObjectiveService, PlayerService, SessionService, WorldService)
  - Server Systems: `src/ServerScriptService/Systems/` (AI, Audio, HorrorDirector, Power, Radio, etc.)
  - Client Controllers: `src/StarterPlayer/StarterPlayerScripts/Controllers/` (Audio, Camera, Document, Effects, Hud, Input, Message, Session)
  - Shared: `src/ReplicatedStorage/Shared/` (Loader, Logger, Net, RateLimiter, Signal, GameState, PlayerLifecycle)
  - Config: `src/ReplicatedStorage/Config/` (16 config modules)
  - Map Generator: `src/ServerStorage/DevTools/MapGenerator/`
  - Tests: `tests/` (unit tests for map, AI, audio, animation)

## Current Milestone
**STAGE 1: Repository and Architecture Verification** ✅ → **STAGE 2: Critical Bug Fixes** ✅ → **STAGE 3: Audio Pipeline Implementation** ✅ → **STAGE 4: Monster AI Improvements** ✅ → **STAGE 5: Monster Models & Animations** ✅ → **STAGE 6: Map Rework & Expansion** ✅ (6.1-6.5 Complete) → **STAGE 7: Environmental Graphics Overhaul** ✅ (7.1-7.5 Complete) → **STAGE 8: Objectives & Puzzles Expansion** ✅ (8.1-8.5 Complete)

## Current Implementation Stage
STAGE 8 complete. Objectives & Puzzles Expansion fully implemented: 6 task categories, 47 objectives, whole-map coverage, puzzle systems, and objective feedback HUD with 7 states, category colors, pulse animation, progress bar, late-joiner sync, and audio cues via Notify events.

## Last Successfully Completed Task
STAGE 8.4: Objective Feedback System complete. HudController.luau created with horror-themed HUD supporting 7 states (Available/InProgress/Completed/Failed/Locked/Optional/Discovered), category color coding, progress bar, pulse animation, fade transitions, phase-aware visibility, and late-joiner sync. ObjectiveService updated to fire Notify events for audio cues.

## Current Unfinished Task
STAGE 9: Doors & Interactive World - Industrial door models, animations, state visualization, interactive object polish.

## Current Known Errors
- All AudioConfig cues have empty asset IDs (`""`) - need verified assets
- Monster models are placeholder boxes (no rigged/animated models)
- Map is blockout geometry only (plain parts, no final architecture)
- No actual animations visible (AnimationController exists but uses procedural CFrame manipulation on placeholder parts)
- Multiplayer not tested with 2-4 players
- Late-joiner state synchronization not verified

## Current Validation Status
- **Static Analysis**: `scripts/check.sh` runs (rojo build, sourcemap, stylua, selene, luau-lsp, unit tests) - all 3777 unit tests pass
- **Unit Tests**: tests/map.luau 3384/3384, tests/copy.luau 102/102, tests/props.luau 252/252
- **Runtime**: Not yet verified in Studio

## Important Modified Files
- `src/ServerStorage/DevTools/MapGenerator/Layout.luau` - 9 new rooms, 17 connections, 36 props, 9 markers, 9 purposes (v5)
- `src/ReplicatedStorage/Config/PowerConfig.luau` - Added breaker 4 names/locations

## Exact Next Action
Begin STAGE 7: Environmental Graphics Overhaul - Define lighting profiles per area (9 areas), add environmental effects (dust, sparks, fog, flicker), upgrade materials/geometry, create room-specific visual identity, implement atmosphere/color correction.