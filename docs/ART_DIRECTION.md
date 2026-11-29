# SKYJAM — Visual Identity & UX Specification

Version: 0.1.1
Primary presentation: 16:9 landscape
Commercial target: Windows PC
Secondary build: Android private QA

## Art direction
A bright sky-adventure with floating islands, warm timber airships, soft clouds, distant sky citadels, and a friendly crew. The tone is optimistic, adventurous, and non-horror. The title screen keeps the illustration visible while the interface stays legible on top.

## Brand palette
| Token | Hex | Use |
|---|---|---|
| Sky Blue | #55B9E4 | Main sky and highlights |
| Deep Ocean | #14559A | Deep sky and panels |
| Night Navy | #071B34 | Dark panel base |
| Warm Gold | #EAB94E | Primary actions, progress, rewards |
| Cloud White | #F5FCFF | Main UI text |
| Island Green | #3B8658 | Floating island vegetation |
| Weather Cyan | #65DAFA | Wind/lightning energy accents |

## Brand assets
- assets/skyjam_icon.svg — application icon and profile emblem.
- assets/skyjam_mark.svg — compact weather mark.
- assets/skyjam_menu.svg — 1600×900 title-screen background illustration.
- Main menu text is rendered as native UI, not baked into the background, so it can be localized.

## Main menu layout
- Full-bleed 16:9 background with a dark translucent shade for text contrast.
- Top-left profile card: avatar icon, captain title, level, XP progress, and QA status.
- Top-right resource bar: coin and gem counters plus gift, calendar, and inbox shortcuts.
- Left navigation: daily tasks, challenges, and achievements.
- Lower-left mission card: first mission summary and co-op/world tags.
- Right-side title panel: SKYJAM identity, tagline, Start Adventure, Multiplayer, Store, Statistics, Settings, How to Play, language, appearance, and exit.
- Bottom footer: build version and PC commercial target.

## Loading UX
1. Engine launch: custom loading view using the same background and app icon.
2. Initial loading sequence: staged messages for floating islands, crew, and weather anchors.
3. When Start Adventure or LAN Host/Join is selected, a second loading view appears before initializing 3D scene nodes.
4. The 3D island, physics props, player, and camera are created only after the player selects a game mode. The title menu no longer waits for the 3D world to initialize.

## Interaction behavior
- Start Adventure initializes a solo mission.
- Multiplayer opens the LAN QA connection panel. This is local-network testing, not public matchmaking.
- Store opens a preview panel. Purchases and payments are disabled in the current QA build.
- Statistics, daily tasks, challenges, achievements, gifts, and inbox open explanatory panels. Full progression/reward backends are not implemented yet.
- Settings switch between Arabic/English and dark/light menu appearance.
- Guide explains the three tools and extraction objective.

## Layout and localization
- Arabic is the default language and uses right-to-left UI direction.
- English uses left-to-right UI direction.
- Controls are kept at touch-friendly sizes, and the UI is designed for landscape orientation.
- The 3D world is lazy-loaded so first paint of the menu is not blocked by scene construction.

## Release polish still required
- Replace/augment vector scene illustration with final production-grade character and environment art.
- Add character portraits, animated UI transitions, final typeface/font licensing, sound feedback, and accessibility settings.
- Validate on physical Android and Windows hardware at actual screen sizes and safe areas.
- Add final adaptive Android launcher icon layers and Windows icon packaging if required by the final distribution pipeline.
