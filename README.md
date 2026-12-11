# Beats & Grooves: 24/7 YouTube radio

An FFmpeg-only 24/7 music stream on an Ubuntu VPS: no OBS, no GUI. Stock footage plays in a shuffled loop under
a music programme with on-screen song captions, a video ID, rotating social banners, branded jingles and
guaranteed airtime for exclusive tracks. It runs as a `systemd` service and survives crashes, restarts and reboots
without losing its place in the playlist.

> ⚠️ **Never commit the YouTube stream key.** It lives in `/etc/ytstream.env` (root, mode 600) as `YT_STREAM_KEY`.
> If it is ever exposed, reset it in YouTube Studio → Go Live → Stream settings.

## What viewers see and hear

| Element | Behaviour |
|---|---|
| Loudness | Every track (songs, exclusives, jingles) levelled once to −14 LUFS, so nothing jumps out or drops away |
| Music | Shuffled-deck rotation: **every song plays exactly once before any song repeats**, then a fresh shuffle |
| Exclusives | One Beats & Grooves exclusive **at least every 60 minutes**, preceded by a jingle; exclusives have their own shuffled deck |
| Jingles | After every 3 songs, in fixed rotation female → male → couple |
| Song caption | **Top centre**, inside the vertical-crop safe zone (long titles wrap), title over a hairline over artist, fades in for 0.5 s, 8 s total, thin Inter Display with a soft drop shadow |
| Video ID | **Bottom centre** `🎦 203624-921842014`, numbers only (names without a number get a stable 8-character code), faint, fades in at the start of every clip for 8 s, then out |
| Social banners | Facebook → Instagram → YouTube lower-thirds, one every 10 min (each platform every 30 min), bottom centre at 58% size, just above the video ID |
| Brand bumpers | **Coos Creations leads**: its logo after every 20 clips (about every 7–8 min) and it wins any clash. Every other own brand in `video/ads` once every 2 hours, staggered (TRC at 0:30, Qualified Helpers at 1:30, …) |

Captions and IDs stay inside the centre 400 px (`SAFE_WIDTH`), so YouTube's vertical 9:16 crop of the
16:9 stream never cuts them. The social banners sit bottom centre at 58% size for the same reason.

All timings live in `radio.conf` (see [`config/radio.conf.example`](config/radio.conf.example)).

## Layout

```
$RADIO_ROOT/                 (default ~/live)
├── radio.conf               station settings (from config/radio.conf.example)
├── app/                     this repository
├── queue/                   drop new files here, then run radio-ingest
├── audio/
│   ├── main/                Epidemic Sound tracks (rotation)
│   ├── exclusive/           Beats & Grooves exclusives (Suno.ai)
│   └── jingles/             branded sound bites
├── video/
│   ├── main/                Pixabay stock footage (rotation)
│   ├── ads/                 own-brand bumpers (Coos Creations = primary)
│   ├── banners/             FB-/IG-/YT- green-screen lower-thirds
│   ├── _originals/          untouched copies of clips trimmed by radio-videocheck
│   └── _excluded/           kept, never played
└── stream/                  generated: normalised video, playlists, captions, state, logs
```

## How it works

```
radio-prestart (every start)            radio-run (one FFmpeg process, realtime)
  read last run's progress                video.txt ─► concat ─► overlay ◄─ banners.mov (looped, transparent)
  advance deck bookmarks                                           │
  deal a new deck only when empty                                  ▼
  plan 6 h of audio and video      ──►    videoids.ass ─►  subtitles   (layer: video IDs)
  write playlists + caption layers        titles.ass   ─►  subtitles   (layer: song captions) ─► H.264 ─┐
                                          audio.txt ─► concat ─────────────────────────────────► AAC ───┴─► FLV ─► YouTube
```

* **The clips stay clean.** `radio-normalise` only converts the picture to 1280×720/30 fps; nothing is burned in.
  Every on-screen element is its own live layer, so another station can reuse the same clips with different overlays.
* **Video IDs are a live subtitle layer** (`videoids.ass`). `radio-prestart` plans the video timeline too (shuffled
  clips plus brand bumpers), so it knows when each clip starts. The 🎦 icon is drawn as two ASS vector shapes (orange
  tile plus white camera) inline with the text, so it stays aligned with IDs of any length. It costs about 8% of one
  CPU core.
* **Banners are keyed once**, when `radio-banners` builds one transparent 30-minute banner track (QuickTime RLE).
  The stream simply loops it as an overlay.
* **Song captions are a second, separate ASS layer** (`titles.ass`) written by `radio-prestart` from the exact programme it plans, so each
  caption starts with its song.
* **The deck survives restarts.** Before each start, `radio-prestart` reads how much audio FFmpeg actually sent
  (`out_time` in `progress.log`), marks every finished item as played and resumes from the first unfinished one.
  A song cut off by a restart replays from the top; "played" always means "heard in full". See
  [docs/scheduling.md](docs/scheduling.md).

## Scripts (`bin/`)

| Script | Use |
|---|---|
| `radio-ingest` | Sort `queue/` into the folders by file name, level new audio, trim end cards from new video, normalise it, rebuild banners |
| `radio-level [--force]` | Loudness-level every track to −14 LUFS (two-pass EBU R128) into `stream/audio_ready/`; also runs hourly from cron |
| `radio-videocheck [--fix] [files]` | Find editor end cards (e.g. CapCut logo) in the last 5 s of clips; `--fix` trims them, keeping originals in `video/_originals/` |
| `radio-normalise [--force]` | Convert clips in `video/main` and `video/ads` to clean 720p30 stream-ready files |
| `radio-banners` | Build `stream/banners.mov` from `video/banners` |
| `radio-prestart` | systemd `ExecStartPre`: advance decks, plan audio and video, write `audio.txt`, `video.txt`, `titles.ass`, `videoids.ass` |
| `radio-run` | systemd `ExecStart`: the FFmpeg command. `OUTPUT=/tmp/t.flv DURATION=60 radio-run` makes a local test |
| `radio-status` | Now playing, next four items, songs left in the deck, last finished |
| `radio-watchdog` | Cron, every minute: restart if the frame counter stalls |
| `radio-stats` | Write `stream/public/now.json`, a public-safe now/next + stats snapshot for the web page ([docs/web.md](docs/web.md)) |
| `radio-musicvideo <tracks>` | Make 1080p music videos from random clips with brand bookends and no on-screen text |
| `radio-short <tracks>` | Make 30 s vertical (9:16) stories: loudest stretch of the track, random clips, title + call to action, logo end card |
| `radio-medialist <dir>` | Write the Markdown media lists in [`media/`](media/README.md) |

## Adding media

```bash
# upload to $RADIO_ROOT/queue (SFTP), then:
~/live/app/bin/radio-ingest
~/live/app/bin/radio-medialist ~/live/app/media   # refresh the lists, then commit them
```

New songs join at the **next** shuffle; the current deck is never reshuffled part-way through. New video clips
join at the next restart.

## Install / upgrade

```bash
git clone https://github.com/cooscreations/24-7-live-streaming-youtube-radio.git ~/live/app
cp ~/live/app/config/radio.conf.example ~/live/radio.conf
sudo install -m 600 -o root -g root /dev/null /etc/ytstream.env
sudoedit /etc/ytstream.env                          # YT_STREAM_KEY=xxxx-xxxx-xxxx-xxxx-xxxx
sudo cp ~/live/app/systemd/ytstream.service.example /etc/systemd/system/ytstream.service
~/live/app/bin/radio-normalise && ~/live/app/bin/radio-banners
sudo systemctl daemon-reload && sudo systemctl enable --now ytstream
crontab -e                                          # lines from systemd/crontab.example
```

Needs FFmpeg with libx264, libfreetype and libass (Ubuntu's `ffmpeg` package has all three) and Python 3.10+.

## Operations

```bash
~/live/app/bin/radio-status                      # now playing / next / deck
systemctl status ytstream                        # service state
journalctl -u ytstream -f                        # FFmpeg warnings
tail -f ~/live/stream/logs/played.log            # every item heard in full: time, kind, deck, title
tail ~/live/stream/logs/scheduler.log            # deals, resumes, programme summaries
tail ~/live/stream/logs/stalls.log               # watchdog restarts
```

If the stream looks frozen, check the **public watch page** in a private window, not Studio's preview.

## The silent-freeze history (why there is a 4-hourly restart)

The stream used to freeze on YouTube for hours while everything looked normal on the server (CPU busy, frame count
climbing, Studio health "Excellent"). The trigger was traced to a rare `[in#1/concat] Error retrieving a packet from
demuxer: Operation not permitted` on the audio input, roughly once every few hours. A corrupt source file, file
descriptor exhaustion, permissions and AppArmor were all ruled out. The working theory is that one bad packet wedges
YouTube's decoder, and nothing local can detect that.

The defence has three layers:

1. `Restart=always`: FFmpeg crashes recover in about 5 s.
2. `radio-watchdog`: a true hang (frame counter stops) restarts within 1 minute.
3. A preventive restart every 4 hours gives a fresh RTMP connection, which clears the undetectable freeze. Since
   the deck bookmark (2026-12), a restart no longer restarts the music from the top of the playlist.

## Capacity

On an 8-vCPU / 16 GB VPS, one 720p/2800 kbps stream with overlays uses about one core and about 350 MB RAM.
There is room for several stations: copy `radio.conf`, use a different `RADIO_ROOT` and service name, and give
the new service its own stream key file.

## Licences

Code: GPL-3.0 (see `LICENSE`). Inter Display font: SIL OFL 1.1 (`assets/licenses/`). The 🎦 icon is rendered
from Noto Color Emoji (OFL 1.1). Music and footage are **not** in this repo. Epidemic Sound tracks need an active
subscription with the YouTube channel cleared. Pixabay footage is under the Pixabay Content License. Suno.ai
tracks: check Suno's current terms, because free-plan output has not been licensed for commercial use.
