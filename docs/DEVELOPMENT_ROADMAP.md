# SKYJAM Development Roadmap

**Current implementation baseline:** V0.3.0 Expanded Systems QA  
**Commercial target:** Windows PC  
**Secondary build:** Android private QA only  
**Engine baseline:** Godot 4.7.2 Stable

## Current state — V0.3.0 Expanded Systems QA

The codebase now contains a broad playable systems slice, rather than only the original V0.2 test island.

### Implemented in the current QA branch
- Three procedural biome identities: Cloudbreak Forest, Sunscar Dunes, and Frostbell Reach.
- Seeded biome set dressing and island-specific palettes.
- Distinct tool-based objective in each biome: Wind turbine, Rain reservoir, and Lightning beacon.
- Three Weather Anchors, three weather tools, Weather Conduit pair combos and Super Combo.
- Dynamic Wind Gust, Rain Surge, and Lightning Surge events.
- Rescue/respawn loop and incident reporting, including local PNG export.
- Sky Colossus with Telegraph, Pressure, Convergence, and Resolution phases, three tool-specific tethers, and extraction gating.
- Four crew loadouts with active abilities and cooldowns: Navigator, Engineer, Rescuer, Pilot.
- Permanent crew airship model, walkable deck collision, boarding ramp, and Flight Deck/Workshop/Crew Quarters/Chart Room/Trophy Gallery station flow.
- Persistent local progression: Sky Bolts, XP/level, mission rewards, three upgrade tracks, profile backups and schema versioning.
- Weekly seeded challenge with one-time-per-seed reward.
- Crew name, banner selection, and LAN-synchronized emotes.
- Offline procedural SFX for tools, weather, combos, rescue, boss, mission start/end and UI.
- Arabic-first RTL and English LTR menus/HUD, dark/light presentation, Android touch controls.
- CI validation for import/runtime, gameplay, UI, airship, islands/progression, Colossus, Hub integration, audio, Windows export and Android QA export.

These are in-repository implementation features and CI tests. A CI pass is not a substitute for physical-device, 1–4 player manual testing or commercial release certification.

## P0 — Stabilize and certify current systems
1. Run manual solo playthroughs on every biome and role.
2. Test all island objectives, extraction, Colossus tethers, weekly challenge, progression rewards, save migration and backup recovery.
3. Test Android touch controls and orientation on physical devices.
4. Test Windows and Android LAN host/client with 2–4 physical players; include packet loss, jitter, disconnect/reconnect and long-session runs.
5. Measure FPS, frame time, memory, temperature, load time, ping and packet loss on named devices.

**Gate:** no blocking defects; all mission loops complete; save data remains valid after interruption; measured performance targets are met on reference hardware.

## V0.3 — Living Sky Islands
**Prototype implementation present:** three biome identities, procedural set dressing, biome-specific tool objectives and deterministic mission seeds.

**Still required for production:**
- Authored reusable island chunks and validated connector graph.
- Reachability/fairness validation across at least 10 seeds per biome.
- Full hazard and resource placement definitions, solo fallbacks and soft-lock prevention.
- Art/lighting polish and performance budgets on physical target hardware.

## V0.4 — Crew Specializations
**Prototype implementation present:** Navigator, Engineer, Rescuer and Pilot roles with active abilities, cooldowns and local selection; LAN role setup is synchronized.

**Still required for production:**
- Balance passes for every solo/role composition.
- Per-role animation, VFX, audio, accessibility feedback and cooldown UI.
- Host-side validation and soak testing of role abilities in 1–4 player sessions.

## V0.5 — Airship Hub & Progression
**Prototype implementation present:** procedural airship, walkable deck/ramp, station interactions, Flight Deck island/role selection, workshop upgrades, crew identity, trophy stats, rewards and versioned local saves.

**Still required for production:**
- Final authored 3D asset (Tripo export or equivalent), UVs, PBR texture sets, LODs, optimized collision and device profiling.
- Fully partitioned, art-complete multi-room interior and safe traversal/navigation for each room.
- Save migration/corruption tests across released versions and platform backup behavior.
- Finalized upgrade balance, visual inventory and cosmetics.

## V0.6 — World Events & Set Pieces
**Prototype implementation present:** Sky Colossus with four phases and three tool-specific tether objectives.

**Still required for production:**
- Full telegraph readability, animation, environmental VFX/audio and authored boss art.
- Difficulty/balance testing for Solo and 2–4 players.
- Long-session/network replication/performance certification.

## V0.7 — Social Layer & Shareability
**Prototype implementation present:** crew name, banner, emotes, weekly seeded challenge and local Incident Report PNG export.

**Still required for production:**
- Steamworks identity, lobbies, friend invitations, Steam Networking/relay and privacy review.
- Validated invite/join/leave/reconnect flow.
- Leaderboards or shared challenge results only after authoritative result validation and anti-cheat review.
- No automatic upload of images or video.

## Release Candidate — Windows PC
- Steam transport and lobby integration completed and reviewed.
- Remove QA-only controls and temporary debug signing/build steps from the public package.
- Verify Windows install, update, uninstall, save retention, rollback and Steam Cloud.
- Complete character animation, authored 3D art, full audio/music, accessibility and localization review.
- Legal/IP, trademark, third-party license, store assets, privacy statements and age-rating checks.
- Physical-device QA and 1–4 player network soak tests completed.
- No open critical/high severity defects.

## Android QA policy
Android remains a private QA artifact in this roadmap. Its APK is debug-signed by CI with a temporary key; later QA builds may require removing the earlier installation. This policy does not authorize a public Android release.
