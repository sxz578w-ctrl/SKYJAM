# SKYJAM

A cooperative, physics-driven weather adventure game.

## Platform strategy
- **Windows PC:** planned commercial launch platform.
- **Android:** internal QA/testing build only; not a public launch target.

## Project status
- [x] Repository initialized
- [x] Godot project scaffold
- [x] First 3D test arena
- [ ] Player movement and camera validation
- [ ] Weather tool prototypes
- [ ] ENet multiplayer spike
- [ ] Steam networking integration
- [ ] Android QA build pipeline

## Open on Android
1. Install the Godot Editor for Android from the official Godot download page.
2. Clone this repository using GitHub or download the repository ZIP.
3. Import the folder containing `project.godot`.
4. Open `scenes/test_arena.tscn` and run the project.

## Build policy
The Android editor is for editing and device-side QA. Windows release builds will be produced by a CI workflow on GitHub Actions after the project and export templates are validated.

See [docs/DEVELOPMENT_ROADMAP.md](docs/DEVELOPMENT_ROADMAP.md).
