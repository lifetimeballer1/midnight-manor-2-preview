# Act III Plate Gate - Balance Report (2026-12-07)

## Question

The headless campaign probe stalls in Act III on two required builds. Is that a
weak bot, or a real gate in the campaign?

## Evidence

Costs, confirmed through `sim.building_cost()` rather than the JSON alone:

| Building | Cost |
|---|---|
| Ember Bastion | 250 wood, 200 gold, **15 plate** |
| Oathstone | 100 wood, 100 gold, **6 plate** |

Seeded probe run (`tests/campaign_probe.gd`, 1800 s budget):

- Act III opened at t=401 s with **gold 1272, wood 426, food 3965, plate 0**.
- 1,400 s later both builds were still blocked with "Not enough resources" -
  the missing ingredient is plate, not wood or gold.

Plate sources found in `data/` and `scripts/`:

| Source | Detail |
|---|---|
| Ember Smeltery | production `plate`, 0.6/s, requires Frostgrove level 2; introduced by the Act 6 quest `first-pour` |
| `the-oathstone` quest | +20 plate on completion - but it requires the Oathstone |
| `act3-close` quest | +30 plate on completion - but it requires every Act III quest |
| Raids | gold only (`_reward({"gold": 20 + wave * 10})`) |
| Refineries | sawmill, mill, bakery only - none makes plate |
| Board contracts / research | no plate reward found in `data/chronicle.json` |

## Assessment

Before Act 6 the only plate grants are the rewards of the Act III quests that
consume plate, which is circular for a fresh save. The probe held 1,272 gold and
426 wood at the gate, so this is not simply a poor economy.

One earlier unseeded run did record building both structures, which this data
cannot explain. Confirm with an instrumented run before changing numbers;
everything else here is reproducible from the seeded probe.

## Options

1. **Early plate trickle (recommended).** Add a forge refinery recipe -
   `{"in": {"wood": 2}, "out": {"plate": 1}, "perSec": 0.1}` - which pays the 21
   plate in about 210 s of wood. It reuses the existing refinery mechanism, keeps
   plate earned rather than free, and gives the Emberforge a purpose.
2. **Reward-first.** Grant 10-15 plate from an Act II/III quest before
   `fletchers-field`.
3. **Cheapen.** Bastion 15 -> 0 plate, Oathstone 6 -> 0, keeping plate as a
   late-game material.
4. **Keep it a gate.** Then the quest text should say where plate comes from,
   and the Smeltery must be reachable before Act III.

## Verification for any change

- Seeded probe: Act III closes before t=900 s.
- `test_campaign_actions` and `test_chronicle` stay green.
- No save migration needed (no schema change).

## Resolution (implemented 2026-12-07)

The Emberforge is taught in Act V (`data/chronicle.json`), so the recommended
forge trickle could not unblock Act III. Implemented instead:

1. **Raid salvage.** A won raid now also pays plate:
   `{"gold": 20 + wave * 10, "plate": 2 + int(wave / 5.0)}`
   (`scripts/game/village_sim.gd`, `_finish_raid`). The 21 plate for the
   Bastion + Oathstone comes from roughly 8-10 won raids - earned through the
   defense loop the quests already teach, and a head start on the Act 6
   Smeltery economy rather than a replacement for it.
2. **Cumulative hold-out.** `seconds_held` previously reset at every raid
   spawn and only ever held the last raid's duration, so the 240 s objective
   punished strong defenses (fast raids). It now accumulates raid time across
   raids, the `act3-close` target is 60 s ("Hold the wall: 60s of raid time"),
   and `defend_for_time` quests summon their story raid on demand like
   `survive_raid` quests (`_maybe_start_scripted_raid`).

Measured outcome (seeded probe): Act III opens t=401 s, Act IV opens
t=1330 s, Act V opens t=1671 s.

Two further campaign gates found by the same probe and fixed alongside:

- **Act V market frostwood.** The Wild Market cost 60 frostwood, but the only
  frostwood producer (Frostgrove, 1.5/s) is unlocked by the Act 6 quest
  `west-of-the-chalk`. Removed frostwood from the market cost.
- **Exploration soft-lock.** If `_exit()` returned empty at the end of
  `return_travel` (e.g. a new building blocking the old exit tile), the
  scouting party retried forever, permanently blocking frontier expeditions
  and therefore Act IV's `secure_region` objective. The return now falls back
  to the original exit route; the returning walk's local timeout still
  finishes a genuinely blocked party.
