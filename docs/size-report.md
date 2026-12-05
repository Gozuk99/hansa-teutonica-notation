# Size report

> **PRELIMINARY.** Generated from the small set of games run during development (a few per board). The
> final report will cover 1000+ games; the numbers below
> will move. `n/a` = that run predates the gzip column.


Generated from 32 self-play games (0 excluded for mismatches). Each cell is **median / p90** bytes per game.

| board / players | games | HTN raw | HTN gzip | engine JSON state raw | engine JSON state gzip | turns |
|---|---:|---:|---:|---:|---:|---:|
| britannia-3 / 3 players | 2 | 6507 / 6507 | 1734 / 1734 | 208768 / 208768 | n/a | 98 / 98 |
| britannia-45 / 4 players | 2 | 4480 / 4480 | 1293 / 1293 | 159438 / 159438 | n/a | 84 / 84 |
| britannia-45 / 5 players | 2 | 7954 / 7954 | 2183 / 2183 | 275925 / 275925 | 15956 / 15956 | 143 / 143 |
| eastern / 3 players | 2 | 5873 / 5873 | 1644 / 1644 | 192148 / 192148 | 12271 / 12271 | 88 / 88 |
| eastern / 4 players | 2 | 6427 / 6427 | 1790 / 1790 | 219707 / 219707 | 13293 / 13293 | 105 / 105 |
| eastern / 5 players | 2 | 6973 / 6973 | 1933 / 1933 | 239769 / 239769 | 14553 / 14553 | 116 / 116 |
| four-five-players / 4 players | 8 | 8585 / 8619 | 2243 / 2265 | 276892 / 278440 | n/a | 126 / 126 |
| four-five-players / 5 players | 4 | 8521 / 9387 | 2216 / 2422 | 281988 / 308017 | n/a | 129 / 134 |
| three-players / 3 players | 8 | 5560 / 5567 | 1505 / 1524 | 186086 / 187250 | 11610 / 11642 | 85 / 85 |

The engine figure is the JSON of the reference engine's final game state (including its action log); the HTN figure is the complete move record with headers, comments stripped. They are not the same information: HTN can rebuild every intermediate position, the stored state only the last.
