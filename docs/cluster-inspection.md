# Elwynn mine clusters

Polestar 0.5.1 • UI map 1429 • Era map percentages • heights and walks in yards.
Each walk starts at the listed entrance. Walks are independent and cannot be summed into a route.
The guide omits the starting heights. A successful replay verifies a mesh path under the Alliance profile. Actual player position and quest eligibility remain unknown.

## Fargodeep • mine/57

Entrance at **39.5, 82.4** from compiled guide line 21117.

| Quest.slot | Objective | Guide point | Height | Walk | Vertices | Guide line |
|---|---|---|---:|---:|---:|---:|
| 47.1 | item 773 | 40.34, 82.53 | 6 | 149.1 | 19 | 21101 |
| 60.1 | item 772 | 40.34, 82.53 | 6 | 149.1 | 19 | 21100 |
| 62.1 | event | 40.6, 82.3 | 13 | 168.2 | 31 | 21099 |
| 87.1 | item 981 | 41.71, 78.03 | 12.8 | 186.1 | 25 | 21118 |
| 91775.1 | item 248002 | 41.62, 79.9 | unknown | unknown | — | 21110 |
| 91775.2 | item 248001 | 40.34, 82.53 | 6 | 149.1 | 19 | 21109 |

47.1, 60.1 and 91775.2 share one walk. The 87.1 target is on the mine floor. The hill overhead is a different destination.

The mesh selected a starting height of 26.909 yards at the guide entrance.

Rejected `Chokepoints.lua` line 98 as an exact start. The router shifted the first point by 23.076 yards horizontally.

## Jasperlode • mine/54

Entrance at **61.6, 54.1** from compiled guide line 21293.

| Quest.slot | Objective | Guide point | Height | Walk | Vertices | Guide line |
|---|---|---|---:|---:|---:|---:|
| 76.1 | event | 60.2, 49.2 | unknown | unknown | — | 21301 |
| 91723.1 | kill 476 | 61.15, 49.26 | 62.2 | 139.0 | 17 | 21302 |
| 91732.1 | item 247816 | 61.64, 53.38 | unknown | unknown | — | 21300 |

NPC 476 also has possible drops for 47.1, 60.1, 91777.1, 91777.2. These links leave other locations open.
The guide lists nine Mining Tools spots for object 562114. Its selected point and the scout target lack heights, so both walks remain unknown.

The mesh selected a starting height of 61.849 yards at the guide entrance.

An independent start from `Chokepoints.lua` line 83 at height 77.8 reached 91723.1 in 162.6 yards over 18 vertices. Keep these two starts separate.

Rejected `Chokepoints.lua` line 76 as an exact start. The router shifted the first point by 0.695 yards horizontally.

See [Phase 09](phases/09.md) for reproduction and the source pins. Guide lines refer to `Polestar_Guides_Alliance/Guides.lua` in the pinned ZIP.
