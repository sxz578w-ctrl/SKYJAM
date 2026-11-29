# SKYJAM

**A cooperative, non-horror weather adventure across floating islands.**

## Platform policy
- **Windows PC:** only planned commercial launch platform.
- **Android:** internal/closed QA build only. No public Android release is planned in this milestone.

## Current prototype
- Procedural 3D floating island and third-person player.
- Three weather anchors and matching tools: Wind, Rain, Lightning.
- Rising Storm Pressure and extraction objective.
- Physics crates affected by wind.
- Local save profile and Incident Report.
- Arabic-first UI with English toggle and dark/light HUD.
- Android touch joystick, camera drag, and on-screen controls.
- ENet host/join for trusted local-network QA.
- GitHub Actions validation and Windows export.

## Open the project on Android
1. Install the official Godot 4.7.2 Android Editor.
2. Download this repository as a ZIP from GitHub.
3. Extract the ZIP on your phone.
4. Import the folder containing project.godot in Godot Editor.
5. Open and run scenes/main.tscn.

Official Android editor: https://godotengine.org/download/android/

## PC build
Pushes to main trigger the GitHub Actions workflow. A successful workflow uploads a Windows preview artifact named SKYJAM-Windows-Preview.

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
- Existing GDD and TDD files remain the design baseline.

## Project status
This is an implementation prototype, not a certified production release. Steamworks integration, polished final art/audio, full multiplayer validation, device performance certification, and final store readiness remain release blockers.
