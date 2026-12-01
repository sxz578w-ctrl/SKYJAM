# SKYJAM — Security, Performance & Release Gates

## Security model

### Current trust boundaries
- Offline mode: all gameplay is local; no account, login, or remote storage.
- LAN QA mode: ENet host/client transport only; intended for trusted closed testing.
- The host owns mission progress and checks tool usage and extraction requests.
- Client transform messages are accepted only from the matching peer id and are clamped to island bounds.

### Required before public online release
- Replace LAN-only ENet transport with a reviewed Steam Networking transport.
- Use Steam identity and lobby ownership.
- Review host migration and disconnect/reconnect behavior.
- Harden movement validation against speed and teleport exploits.
- Add message-rate limits for every RPC class.
- Test malformed, stale, duplicated, and out-of-order messages.
- Do not expose host LAN sessions to the public internet as a production service.
- Never store Steam tickets, API credentials, signing keys, or private tokens in the repository.

## Data and privacy
- Only local profile statistics are saved in user://skyjam_profile.cfg.
- No analytics or telemetry is transmitted by this MVP.
- No email, phone number, account password, or personal profile is requested.
- Save file version is checked before loading profile values.

## Input validation
- Tool identifiers are restricted to wind, rain, and lightning.
- Anchor progress and storm pressure are clamped to 0–100.
- Player coordinates are clamped to the test island bounds.
- Extraction requires all three anchors and proximity to the extraction pad.
- Host-side cooldown blocks rapid repeated tool requests.

## Performance gates
- Windows: measure 60 FPS target at 1280×720 on a named reference machine.
- Android QA: measure 30 FPS target on the actual target phone.
- Measure frame time, RAM, load time, ping, jitter, and packet loss.
- Do not publish minimum hardware claims until measured.
- Keep the prototype physics object count and active lights low.

## Automated checks
GitHub Actions runs:
1. Godot headless editor import and project parse.
2. tests/test_rules.gd for storm, anchor, extraction, and position-boundary logic.
3. Windows Desktop release export.
4. Uploads the Windows build as a workflow artifact.

## Manual device QA
- Import the repository in Godot Android Editor 4.7.2.
- Run the main scene and verify joystick, look drag, tool buttons, objectives, and extraction.
- Verify landscape orientation and safe areas.
- Test Android as a LAN client connected to a Windows PC host.
- Test airplane mode, Wi-Fi interruption, app background/resume, and low-memory behavior.
- Record Godot version, device model, FPS, and reproducible steps with each defect.

## Release blockers
The build is not a production release until all are completed:
- Windows export launches and passes playtest.
- LAN networking tests pass; Steam transport is integrated for public multiplayer.
- Save/load and interruption testing pass.
- No open critical or high-severity defects.
- Controls, UI, sound, accessibility, and localization are reviewed.
- Game title, trademarks, third-party licenses, store assets, privacy statements, and rating requirements are checked.


## V0.2 multiplayer validation additions
- Weather combo requests still enter through the existing tool request path and are processed by the host.
- The host validates each tool against the allowlist, per-peer cooldown, and player presence before accepting a combo step.
- Combo sequences accept only distinct tools from wind, rain, and lightning and expire after the configured 9-second window.
- Combo storm changes and anchor bonuses are computed by GameRules on the host, then replicated as mission state.
- Dynamic event selection and timers are host-owned; clients receive event type and remaining time as display state.
- Gust impulses are applied only to the locally owned player on each peer.
- Fall detection is host-owned. A rescue RPC supplies the accepted spawn position and storm penalty.
- LAN ENet is still closed-test transport only. The new systems have not yet been certified for public internet sessions or Steam Networking.


## V0.3.0 Expanded Systems QA

The CI workflow additionally validates:
- Airship procedural structure, room props, propulsion, fins and propeller animation.
- Three biome builders, animated turbines, objective-to-tool mappings, progression formulas and weekly challenge seed determinism.
- Sky Colossus phase progression, tool-specific tether validation, resolution and replicated state.
- Walkable airship deck/ramp, Flight Deck bootstrap, player placement and station navigation.
- Offline audio stream generation and playback channel setup.

These automated tests are code-level checks. They do not replace manual Android installation/touch testing, Windows playtests, two-to-four-device LAN testing, long-session soak, memory/thermal profiling or security review.

Additional RPCs for crew roles, emotes, mission setup, Colossus state, biome objective state and SFX must remain host-controlled and allowlisted. The current implementation remains a closed LAN QA system; never treat it as a public internet service.
