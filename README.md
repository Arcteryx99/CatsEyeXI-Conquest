# CatsEyeXI-Conquest

Conquest Point exchange addon prototype for Ashita v4, inspired by Sparks.

**Status: Pending CatsEyeXI staff approval. Experimental v0.3.0; not tested in-game. Do not enable active purchasing until staff explicitly approves it.**

## Scope

Three rewards at three captured conquest NPCs are mapped:

| Nation | Reward | Item ID | Reference CP | Zone |
| --- | --- | --- | --- | --- |
| San d'Oria | Royal Squire's Halberd | 16844 | 4,000 | Southern San d'Oria |
| Bastok | Centurion's Axe | 16712 | 4,000 | Bastok Markets |
| Windurst | Mercenary Captain's Scythe | 16776 | 4,000 | Windurst Woods |

Prices are reference values, not verified CatsEyeXI charges. Only the captured NPC in each zone is supported; rank and conquest standing are not validated locally. Manual captures show identical selection sequences for these three rewards, not successful automated purchases. Each command attempts one purchase. No bulk purchasing, automatic retries, live CP balance checks, or automatic NPC reset are implemented.

## Installation

Place conquest.lua and map.lua in Ashita's addons/conquest directory. Load with `/addon load conquest`.

## Commands

| Command | Purpose |
| --- | --- |
| `/conquest list all` | List all mapped rewards |
| `/conquest list sandy`, `/conquest list bastok`, `/conquest list windurst` | Filter rewards by nation |
| `/conquest find <name or ID>` | Search mapped rewards |
| `/conquest slots` | Display free inventory slots |
| `/conquest enable` | Enable experimental purchasing for the session, only after staff approval |
| `/conquest buy <name or item ID>` | Attempt one mapped purchase with NPC menu closed (after approval only) |
| `/conquest cancel` or `/conquest reset` | Stop pending activity and disable purchasing |
| `/conquest record` | Record selected packets locally |
| `/conquest stop` | Stop recording or pending activity |

## Technical review

The prototype uses outgoing NPC interaction (0x01A) and menu selection (0x05B) packets, validates an incoming menu (0x034), suppresses the matching menu while processing, and looks for a matching inventory update (0x020). It includes NPC distance, zone, inventory checks, delayed selections, and timeout protection. Purchasing is disabled on load. A matching inventory update is not definitive transaction proof. Cancel cannot undo a submitted purchase or guarantee menu cleanup; inspect inventory and CP after any timeout. Menu offsets, packet formatting, rank/standing eligibility and runtime behavior require verification.

Diagnostic captures are local and may contain identifiers. Do not publish raw captures.

## Staff approval request

Please review whether this single-purchase design is permitted under the [CatsEyeXI addon policy](https://server.catseyexi.com/addon-policy). Bulk purchasing is not included and would require separate guidance and approval before implementation. Feedback on packet handling, timing, and menu cleanup is welcome.

See [CHANGELOG.md](CHANGELOG.md) for version history.
