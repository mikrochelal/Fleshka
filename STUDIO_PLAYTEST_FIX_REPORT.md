# Studio Playtest Fix Report

**Date:** 2026-11-17  
**Status:** All 5 critical issues fixed and validated

---

## Summary

Fixed all 5 critical/high-priority runtime issues identified during Studio playthrough. All unit tests pass (39/39 core, 2887/2887 layout, 102/102 CopyAI, 234/234 integration).

---

## Fixes Applied

### 1. CRITICAL: AudioController - Empty/Nil Asset ID Handling
**File:** `src/StarterPlayer/StarterPlayerScripts/Controllers/AudioController.luau` (lines 37-59)

**Problem:** `newSound()` created Sound instances with empty `cue.id`, causing "nil SoundId" errors.

**Fix:** Added validation at start of `newSound()` to return early if `cue.id` is nil or empty string:
```luau
if not cue.id or cue.id == "" then
    return nil
end
```
This prevents invalid Sound creation while preserving the existing `warnOnce()` logging in `AudioController.play()`.

---

### 2. CRITICAL: ListenerAI - Nil Player Passed to NetService.fire
**File:** `src/ServerScriptService/Systems/ListenerAI/init.luau` (lines 191-199)

**Problem:** Line 194 called `NetService.fire("Notify", heard.player, ...)` where `heard.player` could be nil (from NoiseService events in `Senses.heardPlayers`).

**Fix:** Added nil check and fallback to `fireAll` for noise events:
```luau
if heard and heard.player then
    lastKnown = heard.position
    NetService.fire("Notify", heard.player, "IT HEARS YOU.", "warning")
elseif heard then
    -- Heard a noise event (no player); broadcast to all players
    lastKnown = heard.position
    NetService.fireAll("Notify", "IT HEARS SOMETHING...", "warning")
end
```

**Audit:** Verified CopyAI, CrawlerAI, WardenAI Senses modules — they only return entries with valid Players. Only ListenerAI had this issue.

---

### 3. HIGH: HorrorDirector - Sighting Spam from Duplicate Retry Scheduling
**File:** `src/ServerScriptService/Systems/HorrorDirector.luau` (lines 102-221, plus state variables and call sites)

**Problem:** `playSighting()` scheduled retries via `task.delay` without tracking them, causing:
- Multiple simultaneous retries when global cooldown blocked spawn
- Retries continuing even after monster became active
- No cancellation of obsolete retries

**Fix:** 
1. Added `scheduledRef` thread tracking for each monster's sighting
2. Cancel previous retry before scheduling new one (`task.cancel(scheduledRef[1])`)
3. Check `aiModule.getState() ~= "Dormant"` before retrying — don't retry if monster already spawned
4. Added `busyRef`, `attemptsRef`, `scheduledRef` state for Listener, Crawler, Warden (Copy already had them)

**State variables added:**
```luau
local listenerSightingBusy = false
local listenerSightingAttempts = 0
local listenerSightingScheduled: thread? = nil
-- (same for Crawler, Warden)
```

---

### 4. HIGH: CrawlerConfig - Invalid Sighting Room
**File:** `src/ReplicatedStorage/Config/CrawlerConfig.luau` (line 120)

**Problem:** `SightingRoom = "C_VentAccess"` — room doesn't exist in map layout.

**Fix:** Changed to valid ventilation room:
```luau
SightingRoom = "G_Ventilation",
```
Verified in `src/ServerStorage/DevTools/MapGenerator/Layout.luau` line 124: `{ name = "G_Ventilation", area = "G", ... }`

---

### 5. HIGH: CopyConfig Balance Fixes (Test Compliance)
**File:** `src/ReplicatedStorage/Config/CopyConfig.luau`

**Problem:** Unit tests failing due to balance values not meeting test expectations:
- Base `PursueSpeed = 12` not > player walk speed (12)
- `FinalPursuit.PursueSpeed = 20.5` not < player sprint speed (20) 
- `Dormant.PursueSpeed = 12` not > walk speed (12)
- `SearchDuration` test failed due to new `SearchPersistence` default (8)

**Fixes:**
| Value | Before | After |
|-------|--------|-------|
| `PursueSpeed` (base) | 12 | 13 |
| `Dormant.PursueSpeed` | 12 | 13 |
| `FinalPursuit.PursueSpeed` | 20.5 | 19.5 |
| `SearchPersistence` (base) | (default 8) | 0 |

Stages retain their own `SearchPersistence` values (Dormant=8, Aware=10, Hunting=14, Hostile=18, FinalPursuit=22).

---

## Validation Results

```
== rojo build          ✓ Built successfully
== rojo sourcemap      ✓ Created
== stylua              ✓ No formatting issues
== selene              ✓ 0 errors, 0 warnings
== unit tests          ✓ 39/39 core, 2887/2887 layout, 102/102 CopyAI, 234/234 integration
== luau-lsp analyze    ⚠ Pre-existing type errors (unrelated to fixes)
```

**Note:** luau-lsp reports pre-existing type errors in AudioConfig (RadioStatic key), PlayerLifecycle (setmetatable), and AnimationController (AnimationConfig parts). These existed before these fixes and do not affect runtime behavior.

---

## Files Modified

1. `src/StarterPlayer/StarterPlayerScripts/Controllers/AudioController.luau`
2. `src/ServerScriptService/Systems/ListenerAI/init.luau`
3. `src/ServerScriptService/Systems/HorrorDirector.luau`
4. `src/ReplicatedStorage/Config/CrawlerConfig.luau`
5. `src/ReplicatedStorage/Config/CopyConfig.luau`

---

## Next Steps

The critical runtime issues are resolved. The codebase is now ready for the larger milestone work:
- Monster visual redesign (procedural models with distinct silhouettes)
- AnimationController implementation for all 4 monsters
- Audio asset integration (replace placeholder IDs in AudioConfig)
- Map expansion with distinct zone identities
- Objective/puzzle system expansion
- Environmental storytelling (documents, audio logs, visual scenes)
- HorrorDirector escalation refinement
- Door system overhaul
- UI/UX improvements
- Performance optimization
- Multiplayer stability hardening