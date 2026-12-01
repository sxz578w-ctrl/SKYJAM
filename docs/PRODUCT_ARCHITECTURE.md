# SKYJAM — Product & Architecture Brief

Version: 1.1
Date: 2026-11-29

## Executive vision
SKYJAM is a bright, non-horror cooperative physics adventure set on floating islands. One to four players form an airship crew and repair weather anchors using wind, rain, and lightning tools. Weather creates understandable player-caused chaos: wind moves loose objects, rain changes storm pressure, and the correct tool stabilizes each anchor. A mission ends with extraction and an incident report.

The first commercial launch target is Windows PC through Steam. Android is a private QA device build only, not a public Android launch.

## Competitive context
- PEAK demonstrates demand for cooperative physics-based adventure and shared risk. SKYJAM does not copy its climbing, mountain traversal, characters, environments, or progression; its central verb is weather manipulation and island stabilization. Reference: https://store.steampowered.com/app/3527290/PEAK
- Content Warning demonstrates how a team-generated incident can become a shareable social artifact. Its horror premise is explicitly excluded from SKYJAM. SKYJAM uses a friendly incident summary rather than a horror filming loop. Reference: https://store.steampowered.com/app/2881650/Content_Warning
- Overcooked! 2 demonstrates readable four-player cooperative tasks under time pressure. SKYJAM applies coordination to spatial objectives and weather tools, not cooking, recipes, kitchens, or level layouts. Reference: https://store.steampowered.com/app/728880/Overcooked__2

## Competitive advantage
The differentiating mechanic is a three-part weather tool system that interacts with the island and mission objectives. Players select the correct weather tool for each anchor while managing a rising storm meter. The same systems create both problem-solving and emergent comedy. Solo completion remains supported; co-op improves coordination but is not required to understand the objective.

## MVP scope in the current code
- One procedural floating island.
- Third-person movement and camera.
- Three weather anchors: Wind, Rain, Lightning.
- Three tools and tool-to-anchor matching.
- Storm Pressure, mission timer, and extraction condition.
- Physical crates affected by the wind tool.
- Incident Report on success or collapse.
- Local profile save using ConfigFile.
- Arabic-first interface with English toggle.
- Dark/light HUD style toggle.
- Android touch joystick, camera drag, and on-screen tool/use/jump buttons.
- ENet host/join over a local network for closed testing.
- Windows export preset and CI validation/build workflow.

## Deferred before public release
- Final art, character animation, sound, music, accessibility pass, and localization review.
- Steamworks identity, lobbies, invitations, relay/P2P transport, achievements, Steam Cloud, and store integration.
- Authoritative multiplayer physics reconciliation for all props.
- Automatic video capture/replay upload.
- Full 1–4 player QA, soak tests, and performance certification.

## Roadmap
1. P0 Technical validation: import, parse, run, device touch check, ENet smoke test, Windows CI export.
2. P1 Vertical Slice: one finished island, two-player session, one polished objective loop, first playtest.
3. P2 Core MVP: four-player mission, three anchors, full rewards and persistence, reconnect policy.
4. P3 Platform QA: Steam lobbies, invitation flow, Android-to-PC test sessions, performance and failure testing.
5. P4 Release Candidate: final content, legal/brand review, Steam store package, release validation.

## Technology stack
| Area | Selected technology | Reason |
|---|---|---|
| Engine | Godot 4.7.2 Stable | Stable release baseline with Android editor support |
| Language | GDScript | Small project footprint and direct Godot integration |
| 3D | Godot 3D with procedural meshes | Keeps the prototype asset-light |
| Physics | Godot Physics 3D | CharacterBody3D for player control; limited RigidBody3D props |
| QA multiplayer | ENet | Direct host/client testing on LAN |
| Commercial multiplayer | Steam Networking / Steamworks adapter | Deferred until integration and credentials are ready |
| Local persistence | ConfigFile in user:// | No account or server needed for MVP |
| CI | GitHub Actions | Windows exports can be built remotely while development uses a phone |

Godot 4.7.2 is the locked stable baseline. Godot 4.8 was RC1 on 2026-11-27 and is not used as the project baseline.

## UX/UI decisions
- Arabic is the default interface language; English can be selected in-game.
- Right-to-left layout is used for Arabic UI.
- Dark HUD is the default; the HUD panel supports a light alternative.
- PC: WASD movement, mouse look (right mouse button captures), Space jump, E use, keys 1–3 select tools.
- Android QA: left virtual joystick, right-side camera drag, on-screen tool/use/jump buttons.
- Mobile controls exist for device testing; they do not imply a public Android release.
- UI surfaces are high contrast, rounded, and sized for touch.
- No game account or login is required for offline mode.

## Data model
Local profile — user://skyjam_profile.cfg

| Section | Key | Type | Purpose |
|---|---|---|---|
| meta | schema_version | integer | Save migration guard |
| profile | runs | integer | Total completed sessions |
| profile | wins | integer | Successful extractions |
| profile | best_time | float | Fastest successful mission |
| profile | updated_unix | integer | Local save timestamp |

Runtime mission state:
- PlayerState: peer_id, transform, input authority, current status.
- MissionState: elapsed time, storm pressure, mission completion.
- AnchorState: anchor id, required tool, progress, active state.
- ToolUse: peer id, tool id, cooldown timestamp.
- IncidentSummary: success, elapsed time, final storm, tool counts.

No remote database is justified for the current offline/LAN MVP. A cloud profile service would add accounts, privacy obligations, operations, and cost without improving the core test objective.

## API and network contracts
The game uses Godot MultiplayerAPI RPC messages rather than a public REST API in the MVP.

| RPC | Direction | Purpose |
|---|---|---|
| request_player_snapshot | client → host | Request current player roster |
| register_remote_player | host → clients | Add a peer avatar |
| unregister_remote_player | host → clients | Remove a disconnected peer |
| _server_receive_player_state | client → host | Send client transform for host validation |
| client_apply_player_state | host → clients | Replicate accepted transforms |
| _server_request_tool_use | client → host | Ask host to process a tool use |
| client_receive_game_state | host → clients | Replicate mission/anchor state |
| _server_request_extraction | client → host | Request extraction validation |
| client_finish_mission | host → clients | Deliver final mission result |

The current ENet transport is for LAN QA. It is not a secure public matchmaking or internet relay service. Do not expose it as the production Steam transport.

## Authentication and security policy
- Offline play has no account authentication.
- LAN test sessions have no public identity provider.
- The host validates peer id, player presence, position bounds, movement delta, tool id, tool cooldown, anchor proximity, and extraction conditions.
- Client requests are checked against the remote sender.
- Mission state is host-owned in connected LAN tests.
- No API keys, passwords, or personal data are stored in the project.
- ENet test packets are not an encrypted production transport. Steam Networking integration and security review are required before public online play.

## Performance goals
- Target 60 FPS at 1280×720 on a defined Windows reference device, to be measured.
- Target 30 FPS on the Android QA reference device, to be measured.
- Keep active physics props limited and replicate only relevant state.
- Use the Compatibility renderer for broad mobile QA compatibility.
- Avoid high-cost real-time water simulation, full-world rigidbody replication, and large particle systems in MVP.

These are test targets, not certified minimum specifications.


## V0.2 — Core fun systems

### Weather Conduit and combos
The center of each mission contains a Weather Conduit. Players stand within 3.0 meters and activate different weather tools within a 9-second shared team window.

| Combo | Storm change | Anchor bonus |
|---|---:|---|
| Wind + Rain | -10 | Rain anchor +24 |
| Rain + Lightning | -10 | Lightning anchor +24 |
| Wind + Lightning | -8 | Wind anchor +24 |
| Wind + Rain + Lightning | -22 | All inactive anchors +18 |

Repeated tools do not complete a combo. A combo chain expires after 9 seconds without a new tool. The host calculates rewards and replicates the result.

### Dynamic weather events
The first event starts after approximately 28 seconds. Later events are separated by a random 38–52 second interval.
- Wind Gust: periodically pushes loose crates and players near the Weather Conduit.
- Rain Surge: reduces storm pressure for 18 seconds.
- Lightning Surge: increases storm pressure for 14 seconds.

The current event and remaining time are replicated to LAN clients.

### Crew rescue
A player who falls below the island is returned to their crew spawn point. Each rescue adds 6 storm pressure. Rescue count is recorded in the mission report. The host performs fall detection and authorizes the position correction.

### Design guardrails
- Combos are a skill reward, not a replacement for using the matching tool at each anchor.
- Event modifiers are time-limited and visible in the HUD.
- The rescue penalty makes risky movement consequential without removing a player from the round.
- All combo IDs and event IDs are allowlisted in GameRules.


## V0.3.0 Implementation Update

The current QA branch has expanded the original MVP with three selectable biome environments, per-biome weather-tool objectives, four crew specializations, an interactive walkable airship deck, persistent upgrades/rewards, weekly seeded challenges, trophy statistics, crew name/banner/emotes, a four-phase Sky Colossus encounter, incident image export and offline procedural SFX.

The local profile now includes versioned progression fields and backup rotation in `scripts/progression_service.gd`. The flight deck and mission orchestration remain concentrated in `scripts/main.gd`; the engineering modularization described in the TDD is still a target, not a fully achieved architecture.

The runtime vessel is procedural geometry and should be treated as an implementation model, not final authored production art. ENet remains a trusted LAN QA transport; Steamworks and public multiplayer are deferred. Android is a private QA artifact only.
