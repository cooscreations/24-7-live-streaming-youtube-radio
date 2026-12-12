# Changelog

## 2026-12-11: v2 launch day

**Live since 2026-12-11 19:17:30 UTC** (cut over from the v1 single-script stream with no key change).

### Station engine
- Shuffled decks: every song plays exactly once per shuffle, no back-to-back repeat across reshuffles, and progress survives restarts (an interrupted song replays from the top).
- Jingles every 3 songs in a fixed female → male → couple order.
- Exclusives guaranteed at least once every 60 minutes, credited "Mark Clulow, Suno.ai".
- Brand bumpers: Coos Creations every 20 clips (it wins any clash); TRC and Qualified Helpers once every 2 h each, staggered. **New:** a bumper never plays while a song title is on screen; it waits one clip instead (6 h simulation: 52 bumpers, 0 overlaps).
- Captions: title and artist at the top centre for 8 s with a 0.5 s fade. Video ID (🎦 + numeric ID) at the bottom centre for 8 s. Both sit inside the vertical-canvas safe zone and are drawn live as separate subtitle layers (not burned in).
- Banners (FB/IG/YT green-screen lower-thirds) keyed live at 58 %, centred, three per 30 min.
- Clean-ups: "(Instrumental Version)" removed from titles, HTML entities decoded, and long collaborations shortened ("A, B & more").

### Audio and video quality
- `radio-level`: all audio levelled to −14 LUFS (two-pass loudnorm, true peak −1 dB), with an hourly cron for new files. The stream plays the originals while a batch runs, so loudness is never mixed. All 172 files levelled: main songs measured about −9 to −12 LUFS, exclusives −13 to −14 LUFS and jingles about −16 LUFS beforehand.
- `radio-videocheck`: scans each clip's last 5 s for an editor end card (a hard cut to dark or frozen frames) and trims it with `--fix`. The CapCut card on the train-bridge clip was removed; a full audit of 192 clips flagged nothing else.
- Every new file runs through levelling and the end-card check on ingest.

### Operations
- Watchdog plus a `stream/MAINTENANCE` flag for planned stops; `SuccessExitStatus=255`; the 4-hourly restart kept.
- Stream key moved out of the unit file into a root-only environment file. **Key rotation is deferred** (Studio offered no option).
- Library after removals (2 duplicate clips, "A Little Shake", "Watch Me Take That Crown"): 165 songs (09:50:06), 3 exclusives, 3 jingles, 192 clips, and 3 brand bumpers.

### Content tools
- `radio-musicvideo`: 1080p music videos from random clips with Coos smoke-logo bookends and no text. Made for all 3 exclusives (`~/live/musicvideos`).
- `radio-short`: 30 s 9:16 story teasers (the loudest stretch of the track, portrait clips first, title plus "This and more exclusive mixes at www.CoosCreations.com/radio", and a logo end card). Made for all 3 exclusives (`~/live/shorts`).
- `radio-stats`: a public-safe `now.json` snapshot (now/next, library, shuffle progress). Publishing it is **on hold**.
- `radio-medialist`: media lists now include total size.

### Web
- `web/radio-page-block.html`: a paste-in GHL block for cooscreations.com/radio (click-to-load player, station numbers, how it's built, Mark's story, Hour of Power call to action, JSON-LD). Dark, fluid, no libraries. **Live on the site** (Mark pasted it in). See `docs/web.md`.
- `docs/exclusives.md`: Suno prompts, lyrics and links for the three exclusives.

### Open
- Check Suno.ai commercial-use terms for the exclusives.
- Decide on ID3/MP4 tags (album, lyrics, URL) and an amber "BEATS & GROOVES EXCLUSIVE" line above exclusive captions (proposed, not approved).
- Public stats endpoint (subdomain, DNS, CORS) to switch on live now-playing (on hold).
- Rotate the stream key when convenient; delete the v1 rollback tree `~/live-old-20261211` once Mark is happy; consider a dedicated `radio` Linux user.
