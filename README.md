# SKYJAM

**A cooperative, non-horror weather adventure across floating islands.**

## Platform policy
- **Windows PC:** only planned commercial launch platform.
- **Android:** internal/closed QA build only. No public Android release is planned for this milestone.

## Current playable preview
- Original floating-island menu background and SKYJAM application icon.
- Animated loading screen and Arabic-first main menu.
- English/Arabic interface toggle and dark/light menu appearance.
- Main menu actions: start mission, LAN multiplayer, settings, controls guide, exit.
- Pause overlay, mission result report, and restart flow.
- Procedural 3D floating island, airship, towers, trees, crates, and low-poly scenery.
- Stylized crew character with player-specific colors, hat, scarf, backpack, face, arms, and boots.
- Third-person movement and camera.
- Three weather anchors and matching tools: Wind, Rain, Lightning.
- Rising Storm Pressure and extraction objective.
- Physical crates affected by the wind tool.
- Local save profile and Incident Report.
- Android touch joystick, camera drag, and on-screen controls.
- ENet host/join for trusted local-network QA.
- GitHub Actions validation and Windows/Android export.

## Open the project on Android
1. Install the official Godot 4.7.2 Android Editor.
2. Download this repository as a ZIP from GitHub.
3. Extract the ZIP on your phone.
4. Import the folder containing project.godot in Godot Editor.
5. Open and run scenes/main.tscn.

Official Android editor: https://godotengine.org/download/android/

## Build downloads
Pushes to main trigger GitHub Actions. Successful runs upload:
- SKYJAM-Windows-Preview
- SKYJAM-Android-QA

Open the latest workflow run:
https://github.com/sxz578w-ctrl/SKYJAM/actions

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
- GDD and TDD files remain the design baseline.

## CI checks
The GitHub Actions pipeline:
1. Imports the project and fails on script parse errors.
2. Starts the main scene and fails on runtime script errors.
3. Runs gameplay rule tests.
4. Verifies the loading screen, main menu, camera, app icon, and menu background.
5. Exports Windows Desktop.
6. Exports Android QA APK.

## Release status
This is an actively tested pre-release prototype, not a certified production release. Steamworks integration, final character/environment animation, final audio, authoritative online multiplayer, full device performance certification, and store readiness remain release blockers.
