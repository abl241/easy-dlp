# easy-dlp

Desktop app for searching YouTube, downloading tagged MP3s and videos, identifying songs, and finding similar music. Built by [Alex Lee](https://github.com/abl241).

[Install](#install) · [Usage](#usage) · [Troubleshooting](#troubleshooting) · [Engineering](#engineering) · [Development](#development)

![easy-dlp's Music workspace with sidebar navigation and search](docs/screenshots/00-hero.png)

## Features

- MP3 downloads tagged with artist, album, cover art, and lyrics when available.
- Search, or paste YouTube and Spotify links (Spotify supplies track info; audio is matched on YouTube).
- Previews before downloading; manual choice of the YouTube match.
- Song identification from a file, YouTube link, microphone, or system audio (macOS).
- Recommendations from macOS Music playlists or an exported playlist XML.
- MP4 video, MP3 audio, and JPG thumbnail downloads.

## Install

### macOS

```sh
curl -fsSL https://raw.githubusercontent.com/abl241/easy-dlp/main/install.sh | bash
```

Installs to `~/easy-dlp` and adds `~/Applications/easy-dlp.app`. Python 3.12, packages, and ffmpeg are installed inside `~/easy-dlp`. Re-run to update; settings are kept. Remove with **Settings → Uninstall**.

<details>
<summary>Install from ZIP</summary>

1. [Download the ZIP](https://github.com/abl241/easy-dlp/archive/refs/heads/main.zip) and unzip.
2. Open **easy-dlp.app**. macOS blocks it because the app is not notarized.
3. **System Settings → Privacy & Security → Security**: click **Open Anyway** next to "easy-dlp" and authenticate. (macOS 14 and earlier: Control-click the app → **Open**.)
4. Open **easy-dlp.app** again → **Open Anyway**. Allow it to control Terminal when asked; setup progress is shown there.

Needed once per download. **Add easy-dlp to Desktop.command** creates a Desktop alias. Don't move the folder after setup.

</details>

<details>
<summary>Windows</summary>

1. Install [Python 3.10+](https://www.python.org/downloads/windows/) with **Add python.exe to PATH** and **tcl/tk and IDLE** enabled.
2. [Download the ZIP](https://github.com/abl241/easy-dlp/archive/refs/heads/main.zip), unzip, and run **Open easy-dlp.bat**. SmartScreen: **More info → Run anyway**.

ffmpeg is installed automatically. Music app integration and live audio capture are macOS-only.

</details>

<details>
<summary>Linux</summary>

```sh
curl -fsSL https://raw.githubusercontent.com/abl241/easy-dlp/main/install.sh | bash
~/easy-dlp/run.sh
```

If Tk fails to load: `sudo apt install python3-tk` (or your distribution's equivalent).

</details>

### YouTube cookies (optional)

The first launch asks for cookies. They're needed when YouTube returns "Sign in to confirm you're not a bot", and for age-restricted or members-only videos.

1. Install a cookie export extension: Get cookies.txt LOCALLY (Chrome, Edge) or cookies.txt (Firefox).
2. Open youtube.com while signed in and export its cookies (Netscape or JSON).
3. Paste into the prompt, or later in **Settings → Cookies → Paste cookies…**.

Saved to the app data folder with owner-only permissions. Cookies grant access to your account; don't share them.

## Usage

### Music

The search box accepts search terms, YouTube links, and Spotify links. **Import links** takes one link per line (one service at a time) and builds a review list without downloading.

- Spotify imports: **Match on YouTube**, review, then download. **Change** picks a different recording.
- **Download all** starts a batch; progress is in **Downloads**, **Recent**, and the activity panel.
- **▶** plays an Apple catalog sample. Right-click → **Play selected YouTube source** plays the actual match.
- macOS: **Add to Apple Music** imports finished songs. **Apple Music only** deletes the MP3 after import; requires Music's *Copy files to Music Media folder* setting.
- macOS: **⋯ → Download to playlist → [playlist]** downloads, tags, and adds the file to an existing Music playlist. The **Add to playlist** dropdown at the top of Music and Playlists sets a default destination. Smart playlists, folders, and XML snapshots are excluded.

### Identify

Choose an audio file or YouTube link → **Identify song**. On macOS, **Microphone** or **Computer audio** → **Listen** records up to 20 s (computer audio needs macOS 13+). Recordings are deleted after recognition. Identification sends an audio fingerprint to Shazam (ShazamIO, unofficial).

**Find similar** shows related tracks. If the lookup returns nothing, it retries once using audio identification. Right-click **Find similar** → **Identify audio, then find similar** to force it.

### Playlists

Browse macOS Music playlists, or **Import playlist XML…**. Select a playlist → **Recommend for playlist**: suggestions from up to eight songs across the playlist, excluding existing tracks, with the source song shown. Playlists are read-only. **Download…** opens the match review in Music.

### Video

Search or paste a link, select **Audio (MP3)**, **Video (MP4)**, and/or **Thumbnail (JPG)**. Defaults: Music, Movies, Pictures; change with **Output folders…**.

Only download content you own or have permission to download.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| "Can't verify the developer" | See *Install from ZIP*, step 3, or use the curl install. |
| Setup interrupted, or `No module named tkinter` / `customtkinter` | Relaunch; setup resumes. Otherwise `~/easy-dlp/run.sh --reset`. Diagnostics: `run.sh --doctor`. |
| "Sign in to confirm you're not a bot" | Add cookies (see above). |
| Wrong recording | **Change** the match; preview the YouTube source. |
| Microphone / system audio / Music access fails (macOS) | **System Settings → Privacy & Security**: grant Microphone, Screen & System Audio Recording, or Automation. The app may be listed as Python or Terminal. Relaunch after changes. |
| Missing artwork, lyrics, preview, or recommendations | Depends on the song and service; audio is unaffected. |
| Update | Re-run the install command. ZIP installs: unzip the new version over the old folder. |

## Engineering

- **UI:** CustomTkinter sidebar app with retained page state; background jobs report through an event queue. Shared song tables, collapsible activity panel, paginated playlist views.
- **Pipeline:** bounded match and download workers feed a separate tagging pool. Output filenames are reserved through tagging/import. Cancellation, rate-limit backoff, and per-stage timing are part of the job lifecycle.
- **Matching and metadata:** artist/title/duration scoring for catalog metadata and YouTube matches. Mutagen writes ID3 tags and artwork; catalog lookups are cached.
- **macOS integration:** AppleScript for the Music library; AVFoundation and ScreenCaptureKit for time-limited audio capture.
- **Recommendations:** merged related-track results from sampled songs, deduplicated against the playlist, with source attribution.
- **Install:** uv-provisioned Python with tkinter, resumable setup keyed on a requirements hash, bundled ffmpeg fallback, quarantine-free curl install.
- **Tests:** job scheduling, imports, matching/discovery, capture, previews, playlist artwork, cookies, uninstall, and native UI behavior. Offline scheduling benchmarks.

Stack: Python 3.10+, CustomTkinter/Tk, yt-dlp, FFmpeg, Pillow, Mutagen, ShazamIO, SpotifyScraper, PyObjC.

Details: [pipeline and benchmarks](docs/PERFORMANCE.md), [UI architecture](docs/UI_OVERHAUL.md).

## Development

```sh
git clone https://github.com/abl241/easy-dlp.git
cd easy-dlp
./run.sh
```

`run.sh` downloads uv to `.tools/`, creates `.venv` with Python 3.12, installs `requirements.txt`, and launches. A system ffmpeg on PATH takes precedence over the bundled one.

```sh
source .venv/bin/activate
python -m unittest discover -s tests                                  # needs a GUI session
python -m unittest discover -s tests -p 'test_*performance.py' -v
python scripts/benchmark_pipeline.py
```

Code is in [`ytdlp_app/`](ytdlp_app/): `gui.py`/`ui.py` (shell), `jobs.py`/`downloader.py` (background work), `metadata/` (tagging), `discovery.py`/`recommendations.py`/`playlists.py` (discovery), `capture.py`/`preview.py` (audio), `cookies.py`, `uninstall.py`.

## License

Personal project under active development; macOS is the primary platform. Depends on third-party services that may change. Dependencies keep their own licenses: [yt-dlp](https://github.com/yt-dlp/yt-dlp/blob/master/LICENSE) is Unlicense; FFmpeg licensing depends on the build.
