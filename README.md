# SKYJAM

**A cooperative, non-horror weather adventure across floating islands.**

## Version 0.2.0 — Weather Combos playtest
- A central Weather Conduit lets the crew combine two different tools within 9 seconds.
- Wind + Rain, Rain + Lightning, and Wind + Lightning grant different storm and anchor bonuses.
- Combining all three tools creates a Super Combo.
- Dynamic weather events: Wind Gust, Rain Surge, and Lightning Surge.
- Wind Gust physically pushes loose cargo and nearby players.
- A fallen player is rescued back to the crew spawn; each rescue increases storm pressure.
- Combo progress, event state, and rescue counts are synchronized in LAN sessions.
- The How To Play guide explains the new systems.

## Platform policy
- **Windows PC:** only planned commercial launch platform.
- **Android:** internal/closed QA build only; no public Android release is planned in this milestone.

## Current playable prototype
- Arabic-first SKYJAM title screen with English toggle and dark/light menu theme.
- Main menu loads before the 3D world; gameplay initializes only after Start Adventure or LAN Host/Join.
- One procedural 3D floating island and third-person player.
- Three weather anchors and matching tools: Wind, Rain, Lightning.
- Weather Conduit, combo rewards, storm pressure, dynamic events, and rescue mechanic.
- Incident Report and local profile persistence.
- Android touch joystick, camera drag, and on-screen controls.
- ENet host/join over a trusted local network for closed testing.
- GitHub Actions validation, gameplay tests, startup UI test, Windows export, and Android QA APK export.

## Open on Android
1. Remove any earlier SKYJAM QA installation before installing this build. The CI workflow creates a temporary debug signing key for each build.
2. Download the latest SKYJAM Android QA ZIP from GitHub Actions.
3. Extract SKYJAM_QA.apk and install it.
4. Open the game in landscape mode. Combine tools at the central crystal to activate Weather Combos.

## PC build
The workflow exports a Windows preview artifact. Windows is the current commercial target; Android remains QA only.

## Controls

### Windows
- WASD: move.
- Right mouse button: capture mouse and look.
- Space: jump.
- E: use selected tool / extract when near the airship pad.
- 1 / 2 / 3: select Wind / Rain / Lightning.
- Escape: pause.

### Android QA
- Left virtual joystick: move.
- Drag on the right side of the screen: look.
- On-screen buttons: select tool, jump, and use.

## LAN QA
- One PC or Android device hosts on UDP port 24567.
- Other devices join using the host's local IP address.
- Keep this test on a trusted local network. ENet QA is not the public Steam multiplayer transport.

## Project documents
- [GDD V1.1 — Production Expansion](docs/GDD_V1.1_Production_Expansion.md): Living Sky Islands, crew roles, airship progression, world events, social systems, and design acceptance gates.
- [TDD V1.1 — Engineering Implementation](docs/TDD_V1.1_Engineering_Implementation.md): modular architecture, island seeds, physics, host-authoritative networking, save model, security, testing, and implementation gates.
- [Product Architecture](docs/PRODUCT_ARCHITECTURE.md)
- [Security & QA](docs/SECURITY_AND_QA.md)
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [Art Direction](docs/ART_DIRECTION.md)

## Release blockers
This is still an early playable prototype, not a production release. Steamworks integration, complete content/animation/audio, full progression/economy, multiplayer authority and network soak tests, performance certification, localization/accessibility review, and final store readiness remain open.
