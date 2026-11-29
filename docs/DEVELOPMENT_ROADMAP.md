# SKYJAM Development Roadmap

**Baseline:** V0.2.0 Weather Combos playtest  
**Commercial target:** Windows PC  
**Secondary build:** Android private QA only  
**Engine baseline:** Godot 4.7.2 Stable

## Current state — V0.2.0
- One procedural test island and third-person character.
- Three Weather Anchors and Wind/Rain/Lightning tools.
- Weather Conduit: pair combos and Super Combo.
- Dynamic events: Wind Gust, Rain Surge, Lightning Surge.
- Crew fall rescue and incident report.
- Arabic-first menu, English toggle, Android touch QA.
- ENet Host/Join on trusted LAN.
- GitHub Actions import, smoke, rules tests, Windows export, and Android QA APK.

This is a playable prototype baseline, not a production release. The actual LAN experience and mobile performance still require manual device testing.

## P0 — Stabilize V0.2
1. Split responsibilities out of scripts/main.gd incrementally.
2. Add regression tests for combos, events, rescue, mission result, and state replication.
3. Validate two-device LAN play and reconnect/error handling.
4. Confirm Android touch controls and Windows input behavior.
5. Capture performance baselines on named devices.

**Gate:** no regression in menu, island mission, local save, or combo/event rules.

## V0.3 — Living Sky Islands
- Implement IslandDefinition, BiomeDefinition, and authored Chunk connectors.
- Deliver three distinct islands: Cloudbreak Forest, Sunscar Dunes, Frostbell Reach.
- Add seeded layout variation for chunk order, resource placement, objective slots, hazards, and weather patterns.
- Validate deterministic reproduction, objective reachability, and route fairness.

**Gate:** at least 10 seeds per island complete without unreachable objectives or soft-locks.

## V0.4 — Crew Specializations
- Add Navigator, Engineer, Rescuer, and Pilot as optional loadouts.
- Keep core weather tools available to every player.
- Add cooldowns, charges, and clear ability feedback.
- Add solo fallbacks so no role is required to finish an objective.

**Gate:** each mission can be completed in Solo and Co-op with any role composition.

## V0.5 — Airship Hub & Progression
- Build Flight Deck, Workshop, Crew Quarters, Chart Room, and Trophy Gallery.
- Add ShipUpgradeDefinition and cosmetic progression.
- Add versioned save schema and migration tests.
- Keep upgrades horizontal and non-pay-to-win.

**Gate:** save/load, migration, backup, and upgrade validation pass.

## V0.6 — World Events & Set Pieces
- Add one complete Sky Colossus environmental encounter.
- Implement Telegraph, Pressure, Convergence, and Resolution phases.
- Use weather tools and combos as the primary interaction.
- Profile VFX, physics, and network replication at 1–4 players.

**Gate:** the event is readable, repeatable, completable, and within performance budget.

## V0.7 — Social Layer & Shareability
- Integrate Steam Lobby, friend invites, and Steam Networking after a dedicated technical spike.
- Add crew banners, names, emotes, and weekly seeded challenges.
- Add local Incident Report export.
- Evaluate optional replay/clip capture only after performance and privacy review.

**Gate:** invite/join/leave flows are stable; no automatic upload of personal data.

## Release Candidate — Windows PC
- Steam transport and lobby integration completed and reviewed.
- Remove QA-only controls and temporary debug signing/build steps from the public package.
- Verify Windows install, update, uninstall, save retention, and rollback behavior.
- Finish audio, accessibility, localization, legal/IP, store assets, and release checklist.
- No critical/high severity defects open.

## Phone-first workflow
- Use GitHub mobile/web for repository review and small edits.
- Use Godot Android Editor for Android QA and scene inspection.
- Use GitHub Actions for Windows and APK CI builds.
- Android is not a commercial release target in this roadmap.
