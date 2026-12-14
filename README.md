# CatsEyeXI-Conquest

Conquest Point exchange addon prototype for Ashita v4, inspired by Sparks.

**Status: Pending CatsEyeXI staff approval. Experimental v0.8.0; not tested in-game. Do not enable active purchasing until staff explicitly approves it.**

## Scope

Three rewards at three captured conquest NPCs are mapped:

| Nation | Supported NPC | Zone / map grid | Reward | Item ID | Reference CP | Minimum rank |
| --- | --- | --- | --- | --- | --- | --- |
| San d'Oria | Aravoge, T.K. | Southern San d'Oria (F-10) | Royal Squire's Halberd | 16844 | 4,000 | 3 |
| Bastok | Rabid Wolf, I.M. | Bastok Markets (E-11) | Centurion's Axe | 16712 | 4,000 | 3 |
| Windurst | Harara, W.W. | Windurst Woods (K-10) | Mercenary Captain's Scythe | 16776 | 4,000 | 3 |

NPC identities match the captured server IDs against the [Darkstar NPC database](https://github.com/DarkstarProject/darkstar/blob/master/sql/npc_list.sql); grid references are from the [Conquest Overseer reference](https://ffxiclopedia.fandom.com/wiki/Conquest_Overseer). Only these exact captured NPCs are supported. Prices and rank requirements are standard reference values, not independently confirmed CatsEyeXI rules. Cross-nation purchases are intentionally blocked. Conquest standing is not yet validated. Manual captures show identical selection sequences for these three rewards, not successful automated purchases. Single purchases and an experimental, separately enabled bulk queue are supported. No automatic purchase retries or automatic NPC reset are implemented.

## Installation

Place conquest.lua and map.lua in Ashita's addons/conquest directory. Load with `/addon load conquest`.

## In-game UI

Use `/conquest ui` to open or close the Ashita ImGui window. It displays recent national CP balances, allegiance, rank, inventory slots, selectable rewards, NPC names, quantity, reference cost, affordability and queue status. Purchase buttons call the same validated command handler as chat commands. Enable commands remain explicit and require staff approval; Cancel / disable stops future sends. Automatic CP refresh runs only during an explicitly requested purchase batch. The UI includes a one-time Refresh CP button. There is no idle polling. Closing the window does not cancel an active queue. Cancel / disable stops the queue and automatic refresh. The UI starts hidden; if ImGui cannot load, chat commands remain available. Runtime compatibility is untested.

## Commands

| Command | Purpose |
| --- | --- |
| `/conquest refresh` | Request updated CP balances |
| `/conquest ui` | Toggle the in-game exchange window |
| `/conquest list all` | List all mapped rewards |
| `/conquest list sandy`, `/conquest list bastok`, `/conquest list windurst` | Filter rewards by nation |
| `/conquest find <name or ID>` | Search mapped rewards |
| `/conquest status` or `/conquest points` | Display recent CP balances, allegiance and rank where available |
| `/conquest slots` | Display free inventory slots |
| `/conquest enable` | Enable experimental purchasing for the session, only after staff approval |
| `/conquest buy <name or item ID>` | Attempt one mapped purchase with NPC menu closed (after approval only) |
| `/conquest enablebulk` | Enable bulk queue for session, only with separate staff approval |
| `/conquest buyamt10 <name or item ID>` | Queue ten purchases (quantity appended to buyamt) |
| `/conquest buyall <name or item ID>` | Queue up to available slots, reference CP and 80 items |
| `/conquest cancel` or `/conquest reset` | Stop pending activity and disable purchasing |
| `/conquest record` | Record selected packets locally |
| `/conquest stop` | Stop recording or pending activity |

## Currency and eligibility checks

Open Status > Currencies in the FFXI client, close the menu, then run `/conquest status`. The passive reader decodes the three unsigned 32-bit CP values from incoming 0x113 at offsets 0x04, 0x08 and 0x0C. These offsets were verified against a CatsEyeXI capture and the displayed balances. No character balances or raw captures are included in the repository.

Purchases require a snapshot no more than 30 seconds old from the same character and zone, a matching home nation, the reference minimum rank, and sufficient CP against the reference price. A purchase attempt invalidates the snapshot. The addon requests currency data using outgoing 0x10F and awaits incoming 0x113. Requests occur before a purchase batch and after each confirmed receipt, including the final item. Requests are at least five seconds apart, with a ten-second response timeout. No periodic requests occur while idle. The manual Currencies menu remains a fallback. Runtime API availability and refresh behavior need testing. These checks are preliminary, not proof of server-side eligibility. Conquest standing, actual CatsEyeXI costs and cross-nation rules still need verification.

## Experimental bulk queue

Bulk purchasing is disabled on load and requires both /conquest enable and /conquest enablebulk after explicit staff approval. The batch is capped at 80 and current free slots/reference affordability. Only one NPC interaction is active at a time. After a matching inventory receipt, the queue waits at least three seconds and requires a fresh currency snapshot showing the expected debit before proceeding. The batch requests this snapshot automatically without opening the Currencies menu. The final debit is checked before the queue ends and automatic refresh stops. A requested currency response missing after ten seconds, no refresh within 45 seconds, unexpected debit, NPC/zone/eligibility change, insufficient CP, full inventory or purchase timeout stops the queue. No automatic retries. Cancel stops future sends, not transactions already submitted. Select a quantity and click Buy quantity (or use a chat command) after approval and enabling purchasing. The initial refresh checks the entire requested quantity against available CP and slots before starting. Remain present while the queue runs; automatic currency refresh is experimental. Receipt matching and actual price, standing, and runtime behavior require testing.

## Technical review

The prototype uses outgoing NPC interaction (0x01A) and menu selection (0x05B) packets, validates an incoming menu (0x034), suppresses the matching menu while processing, and looks for a matching inventory update (0x020). It includes NPC distance, zone, inventory checks, delayed selections, and timeout protection. Purchasing is disabled on load. A matching inventory update is not definitive transaction proof. Cancel cannot undo a submitted purchase or guarantee menu cleanup; inspect inventory and CP after any timeout. Menu offsets, packet formatting, rank/standing eligibility and runtime behavior require verification.

Diagnostic captures are local and may contain identifiers. Do not publish raw captures.

## Staff approval request

Please review whether this single-purchase design is permitted under the [CatsEyeXI addon policy](https://server.catseyexi.com/addon-policy). The experimental bulk queue is separately disabled and must not be enabled without explicit staff approval. Feedback on packet handling, timing, and menu cleanup is welcome.

See [CHANGELOG.md](CHANGELOG.md) for version history.
