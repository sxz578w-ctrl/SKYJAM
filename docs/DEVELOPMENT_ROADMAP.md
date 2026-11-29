# SKYJAM Development Roadmap

## P0 — Technical Spikes
1. Import and run the project in Godot Android Editor.
2. Verify the TestArena loads without parser or resource errors.
3. Add touch controls for Android QA.
4. Prototype one physics interaction.
5. Validate ENet host/client connectivity.
6. Establish a GitHub Actions Windows export pipeline.

## P1 — Vertical Slice
- One small island.
- One complete objective.
- Two-player session.
- Three weather states.
- One tool interaction per player.
- Round result and restart loop.

## P2 — Core MVP
- Four core tools.
- Three Weather Anchors.
- Complete round progression.
- Rewards and persistence.
- Network recovery and reconnect handling.

## P3 — Platform QA
- Four-player load test.
- Steam invitation and lobby flow.
- Android-to-PC QA session.
- Performance, stability, and save-data checks.

## P4 — PC Release Candidate
- Windows export validation.
- Steam build and store preparation.
- Clean install/update testing.
- Final regression and release checklist.

## Phone-only workflow
- Edit and review source through GitHub mobile/web.
- Import and run the project using Godot Editor for Android.
- Use GitHub Actions for Windows builds; a phone is not a practical replacement for validating the final Windows build locally.
