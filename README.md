# CatsEyeXI-Conquest

Conquest Point exchange addon prototype for Ashita v4, inspired by Sparks.

**Status: Pending CatsEyeXI staff approval. Experimental v0.2.0; not tested in-game. Do not enable active purchasing until staff explicitly approves it.**

## Scope

Only one mapped reward at one captured Windurst Woods conquest NPC is supported: Mercenary Captain's Scythe (item ID 16776; reference price 4,000 CP, not verified on CatsEyeXI). Each command attempts one purchase. No bulk purchasing, automatic retries, live CP balance checks, or automatic NPC reset are implemented.

## Installation

Place conquest.lua and map.lua in Ashita's addons/conquest directory. Load with `/addon load conquest`.

## Commands

| Command | Purpose |
| --- | --- |
| `/conquest list` | List mapped rewards |
| `/conquest slots` | Display free inventory slots |
| `/conquest enable` | Enable experimental purchasing for the session, only after staff approval |
| `/conquest buy mrc.cpt. scythe` | Attempt one mapped purchase with NPC menu closed |
| `/conquest cancel` or `/conquest reset` | Stop pending activity and disable purchasing |
| `/conquest record` | Record selected packets locally |
| `/conquest stop` | Stop recording or pending activity |

## Technical review

The prototype uses outgoing NPC interaction (0x01A) and menu selection (0x05B) packets, validates an incoming menu (0x034), suppresses the matching menu while processing, and looks for a matching inventory update (0x020). It includes NPC distance, zone, inventory checks, delayed selections, and timeout protection. Purchasing is disabled on load. A matching inventory update is not definitive transaction proof. Cancel cannot undo a submitted purchase or guarantee menu cleanup; inspect inventory and CP after any timeout. Menu offsets, packet formatting, rank/standing eligibility and runtime behavior require verification.

Diagnostic captures are local and may contain identifiers. Do not publish raw captures.

## Staff approval request

Please review whether this single-purchase design is permitted under the [CatsEyeXI addon policy](https://server.catseyexi.com/addon-policy). Bulk purchasing is not included and would require separate guidance and approval before implementation. Feedback on packet handling, timing, and menu cleanup is welcome.

See [CHANGELOG.md](CHANGELOG.md) for version history.
