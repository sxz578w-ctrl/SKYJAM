# SKYJAM

**A cooperative, non-horror weather adventure across floating islands.**

## Platform policy
- **Windows PC:** only planned commercial launch platform.
- **Android:** internal/closed QA build only; no public Android release is planned in this milestone.

## Version 0.1.1 — startup/menu update
- Main menu and loading UI are built before the 3D world.
- The gameplay island and physics are initialized only after Start Adventure or LAN Host/Join.
- Arabic-first title screen, English toggle, dark/light menu theme.
- Player profile panel, level progress bar, currency counters, utility shortcuts.
- Daily tasks, challenges, achievements, store preview, statistics, settings, and guide panels.
- Custom background artwork and SKYJAM app icon.
- Mission loading overlay during world creation.
- Startup UI automated test checks menu controls and deferred 3D initialization.

## Current playable prototype
- One procedural 3D floating island and third-person player.
- Three weather anchors and matching tools: Wind, Rain, Lightning.
- Rising Storm Pressure and extraction objective.
- Physical crates affected by the wind tool.
- Incident Report and local profile persistence.
- Android touch joystick, camera drag, and on-screen controls.
- ENet host/join over a trusted local network for closed testing.
- GitHub Actions validation, runtime smoke test, gameplay tests, Windows export, and Android QA APK export.

## Open on Android
1. Remove the older SKYJAM QA installation before installing this build. The CI workflow creates a temporary debug signing key for each build.
2. Download the SKYJAM Android QA ZIP from the latest workflow artifact.
3. Extract SKYJAM_QA.apk and install it.
4. Open the game in landscape mode. The loading screen should lead to the SKYJAM title menu.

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
- docs/PRODUCT_ARCHITECTURE.md — vision, competition, UX, architecture, data model, and roadmap.
- docs/SECURITY_AND_QA.md — security boundaries and release gates.
- docs/DEVELOPMENT_ROADMAP.md — production phases.
- docs/ART_DIRECTION.md — title screen, icon, loading, and visual design system.
- GDD and TDD remain the design baseline.

## Release blockers
This is still an early playable prototype, not a production release. Steamworks integration, complete content and animation, finished sound, complete progression/economy, full multiplayer validation, performance certification, accessibility/localization review, and final store readiness remain open.
