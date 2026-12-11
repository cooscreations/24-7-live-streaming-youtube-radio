# Web page: cooscreations.com/radio

`web/radio-page-block.html` is one self-contained block (HTML, scoped CSS, a little plain JS) for a
single **Custom JS/HTML** element in the GoHighLevel page builder.

## Paste-in steps
1. Open the page in GHL Sites, add a full-width section, then one *Custom JS/HTML* element.
2. Paste the whole file (raw copy: <https://raw.githubusercontent.com/cooscreations/24-7-live-streaming-youtube-radio/main/web/radio-page-block.html>).
3. Page settings → SEO meta data:
   * **Title** (≤ 60 chars): `Beats & Grooves | 24/7 Live Radio by Coos Creations`
   * **Description** (≤ 155 chars): `Smooth, uplifting, beat-driven music with world footage and no ad breaks, live 24/7 on YouTube. Curated by Mark Clulow. See how it's built.`
   * Social image: the stream thumbnail or a station still.
4. Preview on phone and desktop, then publish.

Edit points are marked `EDIT:` in the file: YouTube video ID, booking link, stats URL, JSON-LD dates.

## Live data (optional, on hold since 2026-12-11)
`bin/radio-stats` writes `stream/public/now.json` (now/next with clock times, library sizes, shuffle
progress, songs played). It contains station facts only: no paths, keys or host names.

To switch the live card on:
1. Cron: `* * * * * RADIO_ROOT=… /…/bin/radio-stats`
2. Serve `stream/public/` read-only over HTTPS with `Access-Control-Allow-Origin: https://cooscreations.com`
   and `Cache-Control: max-age=30`, e.g. a small OpenResty/nginx site on `radio-api.<domain>`.
3. Set `STATS_URL` in the block to `https://radio-api.<domain>/now.json`.

With `STATS_URL` empty the page shows the static facts and hides the now-playing card.
