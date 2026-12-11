# Scheduling: decks, jingles, exclusives

## Shuffled deck (main and exclusive rotations)

* All songs in a folder are shuffled once (`random.SystemRandom`, OS entropy), giving a **deck**: every order is
  equally likely, so every song has the same chance of every slot.
* The deck is played front to back. **Nothing reshuffles until the last card has played.** If the last song of
  one deck would open the next, it is swapped to a random later position, so there are no back-to-back repeats.
* The deck and the bookmark live in `stream/state/state.json`, not in FFmpeg. Before every start, `radio-prestart`:
  1. reads the last `out_time_us` FFmpeg wrote to `progress.log` (every 5 s), i.e. how much audio really went out;
  2. walks the previous `programme.json` and marks every item that ended before that point as played (logged to
     `logs/played.log`);
  3. resumes at the first unfinished item. A song cut off by a restart is **not** counted and plays again in full.
* Files that disappear are dropped from the deck. New files join the next deck.

Check it: `cut -f2,3 ~/live/stream/logs/played.log | sort | uniq -c` counts plays per deck.

## The programme clock

Each start plans `PROGRAMME_HOURS` (default 6 h, longer than the 4-hourly restart) item by item:

1. **Jingle** if `JINGLE_EVERY` songs have played since the last jingle, or an exclusive is due (with
   `JINGLE_BEFORE_EXCLUSIVE=1`). Jingles rotate in `JINGLE_ORDER`; the rotation position persists across restarts.
2. **Exclusive** if playing the next main song (plus a jingle, if one would follow) would push the time since the
   last exclusive **started** past `EXCLUSIVE_EVERY_MIN`. That guarantees a gap of 60 minutes or less, not
   "60 minutes plus a song". In practice the gap is 56–60 minutes.
3. Otherwise the next **main** song.

## How many exclusives can the station carry?

The hourly slot is **one** exclusive per hour, whatever the number of exclusives. Adding exclusives therefore never
takes time from the main rotation; it only makes each exclusive come round less often:

| Exclusives | Each one plays about every | Main rotation share of each hour |
|---|---|---|
| 3 | 3 h (8 times a day) | ~56 min |
| 6 | 6 h (4 times a day) | ~56 min |
| 12 | 12 h (twice a day) | ~56 min |
| 24 | 24 h (once a day) | ~56 min |

Each hour gives about 4 minutes to the exclusive and its jingle. With the 167 tracks of 2026-12-11 (9 h 55 min),
the main deck needs roughly 10.5 hours of airtime to play every song once.

The real limit appears only if you want more exclusive airtime per hour (`EXCLUSIVE_EVERY_MIN` lower). Every
exclusive slot costs about 4 minutes:

| `EXCLUSIVE_EVERY_MIN` | Exclusive share | Main share |
|---|---|---|
| 60 | ~7% | ~93% |
| 30 | ~13% | ~87% |
| 15 | ~27% | ~73% |
| 4 | ~100% | none: the station is all exclusives |


## Brand bumpers vs song titles
A brand bumper (Coos Creations smoke logo, TRC, Qualified Helpers) never plays while a song's title and artist
are on screen (song start −0.5 s to start + TITLE_SECONDS + fade + 0.5 s). If one is due then, it waits until
after the next clip and is checked again. Simulated 6 h: 52 bumpers, 0 overlaps.
