# SKYJAM

**A bright, non-horror cooperative weather adventure across floating islands.**

## Version 0.3.0 — Expanded Systems QA Build

### Playable mission systems
- Three selectable procedural biomes: Cloudbreak Forest, Sunscar Dunes, and Frostbell Reach.
- Deterministic biome set dressing and per-mission seeds.
- Three Weather Anchors with matching Wind, Rain, and Lightning tools.
- A distinct island objective in each biome:
  - Cloudbreak Forest: restart the central turbine with Wind.
  - Sunscar Dunes: refill and cool the oasis reservoir with Rain.
  - Frostbell Reach: energize the frozen beacon with Lightning.
- Weather Conduit combos: pair combos and the three-tool Super Combo.
- Dynamic events: Wind Gust, Rain Surge, and Lightning Surge.
- Sky Colossus encounter with Telegraph, Pressure, Convergence, and Resolution phases; three tool-specific tethers are required to defeat it.
- Storm Pressure, fall rescue, extraction rules, and an Incident Report.

### Airship hub and crew
- Permanent SKYJAM airship model based on the owner-approved visual reference.
- Walkable upper deck with collision and boarding ramp.
- Flight Deck selection for island, crew role, and launch.
- Workshop upgrades for tool calibration, storm shielding, and rescue training.
- Crew Quarters role selection: Navigator, Engineer, Rescuer, and Pilot.
- Chart Room station and Trophy Gallery statistics.
- Persistent crew name and banner color, plus synchronized crew emotes.
- Pilot extraction beacon and role ability cooldowns.

### Progression and usability
- Local versioned profile with backup rotation, Sky Bolts, XP, levels, rewards, upgrade levels, best time, combo/rescue totals, boss defeats, and weekly challenge records.
- Deterministic weekly challenge seed and one-time weekly reward per seed.
- Incident Report can be exported locally as a PNG.
- Procedural offline SFX for tools, weather, combos, rescue, boss, mission start/end, and UI.
- Arabic-first RTL menu and HUD with English toggle; dark/light presentation.
- Android landscape QA controls: virtual joystick, right-side look drag, and on-screen action buttons.

## Platform policy
- **Windows PC:** planned commercial launch platform.
- **Android:** internal/closed QA build only. This APK is not a public Google Play release.
- **Networking:** ENet host/join for trusted LAN testing. This is not public internet matchmaking or Steam Networking.

## Android installation
1. Remove any earlier SKYJAM QA installation before installing this build. CI uses a temporary debug signing key, so a later QA build may not update over the earlier signature.
2. Download the latest `SKYJAM_QA.apk` from the GitHub Actions artifact.
3. Install it on an ARM64 Android device.
4. Open in landscape orientation.
5. Select Start Adventure to open the walkable airship hub. Use the Flight Deck to choose an island/role, buy upgrades, or start the weekly challenge.
6. Explore the ship and press E (or Use on touch controls) near the stations. In a mission, use the correct tool at each Weather Anchor and the island objective.

## Controls

### Windows
- WASD: move.
- Right mouse button: capture mouse and look.
- Space: jump.
- E: interact / use / extraction.
- 1 / 2 / 3: select Wind / Rain / Lightning.
- Escape: pause.

### Android QA
- Left virtual joystick: move.
- Drag on the right side: look.
- On-screen buttons: select tool, jump, use, and role ability.

## LAN QA
- One PC or Android device hosts on UDP port 24567.
- Other devices join using the host's local IP address.
- Keep this test on a trusted local network. ENet QA is not a secure public matchmaking transport.

## Project documents
- [GDD V1.1 — Production Expansion](docs/GDD_V1.1_Production_Expansion.md)
- [TDD V1.1 — Engineering Implementation](docs/TDD_V1.1_Engineering_Implementation.md)
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [Product Architecture](docs/PRODUCT_ARCHITECTURE.md)
- [Security & QA](docs/SECURITY_AND_QA.md)
- [Art Direction](docs/ART_DIRECTION.md)

## Release blockers — do not treat this QA build as a production release
- The runtime airship and biome assets are procedural geometry. The final exported Tripo GLB/FBX model, authored UVs/material texture maps, LODs, and collision optimization have not been supplied or integrated.
- The visual ship interior has deck props/stations and a walkable deck; it is not yet a fully partitioned multi-room ship with production navigation/collision for every room.
- Final character models, animation sets, polished VFX, music, accessibility review, font/licensing review, and complete localization QA remain.
- Steamworks identity/lobbies/invites/Steam Networking, internet relay, reconnect policy, production host authority, and server security review remain.
- Four-player network soak, latency/loss testing, save corruption/migration testing on physical devices, performance/thermal profiling, and platform certification remain.
- Windows is the commercial target. Android stays private QA until an explicit platform/release decision.

## CI validation
GitHub Actions uses Godot 4.7.2 Stable to import and parse the project, launch the main scene, run gameplay/UI/airship/island/progression/Sky Colossus/Hub/audio tests, and export Windows plus Android QA artifacts.
