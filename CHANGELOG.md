# Changelog

## 0.8.0 — Purchase-scoped currency refresh
- Refresh CP automatically before a requested batch and after each matching receipt, including the final item.
- Check initial batch affordability and verify each expected debit before continuing or completing.
- Stop automatic requests on completion, cancellation or failure; no idle polling.
- Keep manual one-time Refresh CP and existing approval, eligibility and rate-limit checks.
- Match currency request header to the supplied Sparks reference; CatsEyeXI runtime untested.

## 0.7.0 — Automatic currency refresh
- Request currency data using outgoing 0x10F and consume incoming 0x113.
- Refresh on UI opening, every 15 seconds while idle and after bulk receipts as needed.
- Five-second minimum request interval, ten-second response timeout and one outstanding request.
- Add Refresh CP and auto-refresh toggle; cancel also disables auto refresh.
- Keep expected-debit checks, approval gates and manual fallback; CatsEyeXI runtime untested.

## 0.6.0 — In-game exchange UI
- Add optional Ashita ImGui window for balances, reward selection, quantity, reference costs, inventory and queue status.
- Route UI purchase buttons through the existing validated command handler.
- Repair malformed bulk command handler from v0.5.0.
- Keep explicit approval enable commands and attended currency refresh; runtime untested.

## 0.5.0 — Experimental attended bulk queue
- Add buyamtN and buyall with separate session enable.
- Cap batches at 80, available inventory and reference affordability.
- Require a matching receipt and a fresh manually refreshed CP snapshot with expected debit before the next purchase.
- Stop on timeout, changed eligibility, unexpected debit or cancellation; no retries.
- Runtime untested; separate staff approval required.

## 0.4.0 — Currency validation prototype
- Decode all three CP balances from verified incoming 0x113 offsets.
- Add status and points commands; display allegiance and rank where supported.
- Require a recent same-character/zone snapshot, matching home nation, reference rank and sufficient reference CP before a purchase attempt.
- Document exact captured NPC names, zones, map grids and rewards.
- No automatic currency requests, cross-nation purchases or standing validation.
- Runtime untested; staff approval still pending.

## 0.3.0 — Three-nation experimental support
- Add Royal Squire's Halberd and Centurion's Axe, retaining Mercenary Captain's Scythe.
- Map the three captured NPCs and menu IDs; all three manual captures use the same selection sequence.
- Add nation list filters, item search, numeric item ID lookup and consistent inventory slot counting.
- Reference prices only; no live CP or rank/standing validation.
- Single purchases only, disabled by default; not tested in-game or approved.

## 0.2.0 — Experimental staff review
- Single-reward purchase prototype for Windurst Woods.
- Explicit session enable, NPC/menu validation, inventory checks, delays and timeouts.
- Diagnostic capture retained; no automatic retries or bulk purchases.
- Not tested in-game or approved.

## 0.1 — Diagnostic prototype
- Passive packet capture and inventory checks.
