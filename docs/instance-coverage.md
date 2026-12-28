# Polestar 0.5.1 instance coverage

Run `python3 -B -m tools.instances ../scratch generated/phase05 --report` from the repository root.
See the [quest audit](instance-audit.md) and [evidence rules](decisions/007-instances.md).

Map is the instance ID. Doors count recorded entrance choices, including wing and faction variants.
Actors count NPCs and objects tagged to this instance. Bosses include optional, rare and event rows.
Encounters count rows with a client encounter ID. Starts count page quests with an indoor starter.
Gates include optional and source-only rules. Returns count evidenced paths requiring re-entry.
Handoffs count direct indoor transitions. Zero indicates no matching evidence.

## Dungeons

| Key | Map | Doors | Wings | NPCs | Objects | Bosses | Encounters | Pages | Starts | Gates | Returns | Handoffs |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `alcaz-prison` | 2994 | 1 | 0 | 16 | 0 | 5 | 5 | 14 | 6 | 0 | 0 | 0 |
| `blackfathom-deeps` | 48 | 1 | 0 | 33 | 6 | 8 | 7 | 15 | 2 | 0 | 0 | 0 |
| `blackmaw-hold` | 2974 | 1 | 0 | 26 | 4 | 9 | 7 | 12 | 0 | 0 | 0 | 0 |
| `blackrock-depths` | 230 | 1 | 0 | 87 | 7 | 38 | 21 | 54 | 12 | 2 | 5 | 9 |
| `blackrock-spire` | 229 | 2 | 0 | 85 | 8 | 30 | 14 | 87 | 8 | 0 | 2 | 4 |
| `city-of-dalaran` | 2959 | 2 | 0 | 21 | 3 | 9 | 9 | 8 | 1 | 2 | 0 | 0 |
| `deadmines` | 36 | 1 | 0 | 24 | 8 | 10 | 8 | 10 | 0 | 0 | 0 | 0 |
| `dire-maul` | 429 | 4 | 3 | 77 | 16 | 23 | 19 | 49 | 20 | 1 | 3 | 6 |
| `excavation-site-wetlands` | 2998 | 1 | 0 | 22 | 1 | 4 | 4 | 14 | 2 | 0 | 0 | 2 |
| `gnomeregan` | 90 | 1 | 0 | 32 | 9 | 6 | 5 | 31 | 12 | 1 | 0 | 2 |
| `kroldok-stronghold` | 3039 | 1 | 0 | 20 | 0 | 6 | 5 | 9 | 0 | 2 | 0 | 0 |
| `maraudon` | 349 | 1 | 0 | 41 | 7 | 11 | 8 | 13 | 2 | 1 | 0 | 1 |
| `ragefire-chasm` | 389 | 1 | 0 | 12 | 0 | 4 | 4 | 8 | 1 | 0 | 0 | 1 |
| `razorfen-downs` | 129 | 1 | 0 | 28 | 7 | 6 | 6 | 10 | 2 | 0 | 0 | 1 |
| `razorfen-kraul` | 47 | 1 | 0 | 37 | 7 | 9 | 6 | 12 | 2 | 0 | 0 | 0 |
| `ruins-of-lordaeron` | 2999 | 1 | 0 | 27 | 3 | 8 | 7 | 15 | 1 | 0 | 0 | 0 |
| `scarlet-monastery` | 189 | 5 | 4 | 44 | 15 | 14 | 7 | 14 | 3 | 1 | 0 | 0 |
| `scholomance` | 289 | 1 | 0 | 45 | 10 | 17 | 14 | 56 | 0 | 2 | 1 | 0 |
| `shadowfang-keep` | 33 | 1 | 0 | 35 | 11 | 13 | 8 | 9 | 0 | 0 | 0 | 0 |
| `stormwind-stockade` | 34 | 1 | 0 | 11 | 0 | 6 | 5 | 6 | 0 | 0 | 0 | 0 |
| `stratholme` | 329 | 3 | 2 | 62 | 16 | 22 | 19 | 64 | 3 | 1 | 0 | 2 |
| `sunken-temple` | 109 | 1 | 0 | 36 | 4 | 10 | 8 | 21 | 0 | 0 | 0 | 0 |
| `the-drowned-city` | 2970 | 1 | 0 | 22 | 4 | 9 | 6 | 8 | 0 | 0 | 0 | 0 |
| `the-hall-of-thanes` | 3065 | 1 | 0 | 11 | 4 | 4 | 4 | 5 | 1 | 0 | 0 | 0 |
| `the-shapers-terrace` | 3001 | 1 | 0 | 10 | 0 | 11 | 11 | 7 | 0 | 0 | 0 | 0 |
| `uldaman` | 70 | 3 | 0 | 41 | 14 | 11 | 8 | 32 | 6 | 0 | 0 | 4 |
| `wailing-caverns` | 43 | 1 | 0 | 25 | 6 | 9 | 8 | 9 | 0 | 0 | 0 | 0 |
| `zulfarrak` | 209 | 1 | 0 | 36 | 9 | 12 | 8 | 15 | 0 | 1 | 0 | 0 |

## Raids

| Key | Map | Doors | Wings | NPCs | Objects | Bosses | Encounters | Pages | Starts | Gates | Returns | Handoffs |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `ahnqiraj-temple` | 531 | 1 | 0 | 38 | 1 | 19 | 9 | 83 | 49 | 0 | 0 | 46 |
| `blackwing-lair` | 469 | 2 | 0 | 21 | 1 | 11 | 8 | 7 | 1 | 1 | 0 | 0 |
| `molten-core` | 409 | 1 | 0 | 38 | 2 | 11 | 10 | 9 | 1 | 2 | 0 | 0 |
| `naxxramas` | 533 | 1 | 0 | 58 | 2 | 22 | 15 | 92 | 0 | 1 | 0 | 0 |
| `onyxias-lair` | 249 | 1 | 0 | 1 | 0 | 1 | 1 | 4 | 0 | 2 | 0 | 0 |
| `ruins-of-ahnqiraj` | 509 | 1 | 0 | 30 | 1 | 6 | 6 | 5 | 0 | 0 | 0 | 0 |
| `zulgurub` | 309 | 1 | 0 | 57 | 11 | 14 | 10 | 87 | 13 | 0 | 0 | 0 |

## Named outside the journal

- `hyjal-summit` has 20 players and 13 bosses according to the guide. Source-only gate count is 0.
- `the-barrow-deeps` has 10 players and 8 bosses according to the guide. Source-only gate count is 1.
