# 24/7 YouTube Stream — Setup & Ops Notes

FFmpeg-only pipeline running on an Ubuntu VPS — no OBS, no GUI, no VNC. FFmpeg loops local video/audio files and pushes directly to YouTube's RTMP ingest as a `systemd` service, so it survives reboots and crashes unattended.

> ⚠️ **Do not commit your real YouTube stream key to this repo.** Treat it like a password — this doc uses `<STREAM_KEY>` as a placeholder throughout. Regenerate it from YouTube Studio → Go Live → Stream Settings if it's ever exposed.

## Architecture

- **Video**: raw clips in `/home/ccadmin/live/video/*.mp4` (mixed formats) → normalized once to consistent 1280x720/30fps/H.264 in `/home/ccadmin/live/stream/video_normalized/`. Marketing/brand clips live in `/home/ccadmin/live/video/_excluded/` and are kept out of rotation, except one bumper (`coos_icon_square_intro-logo_smoke.mp4`) inserted every 20 clips.
- **Audio**: Epidemic Sound tracks in `/home/ccadmin/live/audio/house/*.mp3`, used as-is.
- **Playlists**: `/home/ccadmin/live/stream/video.txt` and `audio.txt` — FFmpeg concat-demuxer file lists, each looped independently forever (`-stream_loop -1`), so video and audio cycle at their own lengths rather than being forced to restart together.
- **Output**: single FFmpeg process muxes both into FLV and pushes to `rtmp://a.rtmp.youtube.com/live2/<STREAM_KEY>`.
- **Service**: `/etc/systemd/system/ytstream.service`, runs as user `ccadmin`, `Restart=always`.

## Rebuilding after adding new files

```bash
# Video (re-normalize + rebuild playlist with bumper every 20 clips)
for f in /home/ccadmin/live/video/*.mp4; do
  name=$(basename "$f")
  ffmpeg -i "$f" -vf "scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2,fps=30" \
    -c:v libx264 -preset medium -crf 21 -pix_fmt yuv420p -an \
    "/home/ccadmin/live/stream/video_normalized/$name"
done

# Audio playlist (escapes apostrophes in filenames — Epidemic Sound titles often have them)
cd /home/ccadmin/live/audio/house
> /home/ccadmin/live/stream/audio.txt
for f in *.mp3; do
  escaped=$(printf '%s' "$PWD/$f" | sed "s/'/'\\\\''/g")
  echo "file '$escaped'" >> /home/ccadmin/live/stream/audio.txt
done

sudo systemctl restart ytstream
```

## The freeze issue — what we learned

Stream would silently freeze on YouTube for hours (health indicator stayed "Excellent" throughout) while looking completely normal server-side (CPU active, frame count climbing, no crash). Root cause narrowed to a rare `[in#1/concat] Error retrieving a packet from demuxer: Operation not permitted` on the audio input, occurring roughly once per several hours of continuous runtime. **Ruled out**: corrupt source file, file-descriptor exhaustion, filesystem permissions, AppArmor denials. Best working theory: an isolated bad packet occasionally wedges YouTube's decoder on their end while our local encoder has no way to detect it — no local metric (CPU, frame count, bitrate) reflects this failure mode.

**Three-layer defense now in place** (all in `crontab -l`):

1. **Crash recovery** — `systemd Restart=always`, ~5s recovery on any FFmpeg crash (broken pipe, etc.)
2. **Stall watchdog** — `watchdog.sh` runs every minute, force-restarts if the frame counter in `progress.log` hasn't advanced (a true hang)
3. **Preventive restart** — full restart every 4 hours regardless, since a fresh RTMP connection clears the "silently wedged" freeze that nothing else can detect

Worst-case downtime is now bounded to ~4 hours instead of unbounded/unnoticed.

## Operations cheat sheet

```bash
sudo systemctl status ytstream              # current state
sudo journalctl -u ytstream -f               # live logs
sudo systemctl restart ytstream              # manual restart
tail -20 /home/ccadmin/live/stream/logs/stalls.log     # watchdog-triggered restarts
tail -20 /home/ccadmin/live/stream/logs/restarts.log   # every service start
tail -f /home/ccadmin/live/stream/progress.log         # live frame/bitrate feed
crontab -l                                   # confirm watchdog + preventive restart are active
```

If it ever looks frozen, check the actual **public watch page** in an incognito window, not just Studio's dashboard — Studio's preview can occasionally lag behind actual state.

## Creating a new stream (e.g. a reggae channel)

**VPS specs**: 8 vCore / 16GB RAM / 480GB NVMe, unlimited traffic on a 1Gbit/s port (IONOS VPS 8-16-480). The house stream measured at only **~72-74% of a single core** and **~280MB RAM** — roughly 9% of total CPU capacity. There's headroom for several more streams at the same settings, and unlimited traffic means bandwidth is a non-issue regardless of how many run concurrently. Reggae can run fully alongside house at matching 720p/2800kbps settings with no tradeoffs — no need to lower quality or choose replace-vs-alongside.

Steps to stand up a second, independent stream:

1. **New YouTube live stream** in Studio → Go Live → get a new stream key + URL (same `rtmp://a.rtmp.youtube.com/live2/` endpoint, different key).
2. **New folders**: `/home/ccadmin/live/video_reggae/`, `/home/ccadmin/live/audio/reggae/` — upload content via the same SFTP/FileZilla setup.
3. **Normalize + build playlists** exactly as above, but into a separate path, e.g. `/home/ccadmin/live/stream_reggae/`.
4. **New systemd service** — copy `ytstream.service` to `ytstream-reggae.service`, update all paths and the stream key, give it a distinct `ExecStart`.
5. **New watchdog + cron entries** — copy `watchdog.sh` to `watchdog-reggae.sh` pointing at the new `progress.log`, and add its own `* * * * *` and `0 */4 * * *` cron lines targeting `ytstream-reggae`.
6. `sudo systemctl daemon-reload && sudo systemctl enable --now ytstream-reggae`.

Everything from the normalize script, apostrophe-escaping, bumper-insertion logic, and the three-layer resilience setup carries over directly — just duplicate the pattern under new names/paths per stream.
