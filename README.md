# easy-dlp

**Find music, preview it, and build a library you can keep.**

A Python desktop app by [Alex Lee](https://github.com/abl241) for searching YouTube, saving tagged music and videos, identifying songs, and discovering what to listen to next.

[Get started](#get-started) · [How to use it](#how-to-use-it) · [Engineering highlights](#engineering-highlights) · [Development](#development)

![easy-dlp's Music workspace with sidebar navigation and search](docs/screenshots/00-hero.png)

## What you can do

- **Save music with useful details.** Download MP3s with artist, album, cover art, and lyrics when available.
- **Search or paste a link.** Look up music and videos, or import YouTube and Spotify links to review a list of tracks.
- **Listen before downloading.** Play short previews, open the source in your browser, or choose a different YouTube match.
- **Identify a song.** Use an audio file or YouTube link. On macOS, you can also listen through your microphone or capture computer audio.
- **Explore your playlists.** Browse playlists from the macOS Music app or an exported playlist XML file, then find similar songs.
- **Save video and artwork.** Choose MP4 video, MP3 audio, JPG thumbnails, or a combination.

Spotify links supply track information; easy-dlp finds matching recordings on YouTube. It does not download audio from Spotify. Apple Music integration uses the Music app on your Mac; an Apple Music subscription is not required to save local MP3s.

## Get started

### macOS (recommended: one command)

Open **Terminal** (press Cmd-Space, type `Terminal`, press Return), paste this line, and press Return:

```sh
curl -fsSL https://raw.githubusercontent.com/abl241/easy-dlp/main/install.sh | bash
```

That's it. No Homebrew, Python, or FFmpeg install is needed: the installer downloads easy-dlp to `~/easy-dlp`, sets up its own private copy of Python and FFmpeg inside that folder, adds **easy-dlp** to your Applications folder, and opens it. Setup takes a minute or two; leave the Terminal window open until it says **Done!**

Afterward, open easy-dlp from Spotlight, Launchpad, or **Applications** like any other app. Run the same command again any time to update; your settings are kept. To uninstall, delete `~/easy-dlp` and `~/Applications/easy-dlp.app`.

If setup is interrupted (window closed, Wi-Fi dropped), just open easy-dlp again and it picks up where it left off.

<details>
<summary><strong>macOS: install from the ZIP instead</strong></summary>

1. [Download the project ZIP](https://github.com/abl241/easy-dlp/archive/refs/heads/main.zip) and unzip it.
2. Double-click **easy-dlp.app** in the folder (Finder may show it as **easy-dlp**).
3. macOS will say it **can't verify the developer** and won't open it. This happens with any app that hasn't been through Apple's paid notarization; the one-command install above avoids it. To allow it once:
   1. Click **Done** (not *Move to Trash*).
   2. Open **System Settings → Privacy & Security** and scroll down to **Security**.
   3. Next to *"easy-dlp" was blocked to protect your Mac*, click **Open Anyway**, then enter your password.
   4. Double-click **easy-dlp.app** again and choose **Open Anyway**.

   On macOS 14 or earlier, you can instead Control-click the app, choose **Open**, then **Open**.
4. If asked, allow easy-dlp to control **Terminal**; it uses a Terminal window to show setup progress.
5. Leave the Terminal window open until the app appears. The first launch downloads Python, FFmpeg, and the app's packages; later launches are fast.

You only have to allow it once: the first launch clears the warning for the rest of the folder. For a Desktop shortcut, double-click **Add easy-dlp to Desktop.command**. Keep the project folder where it is after setup.

</details>

<details>
<summary><strong>Windows setup</strong></summary>

1. Install **Python 3.10 or newer** from [python.org](https://www.python.org/downloads/windows/). Enable **Add python.exe to PATH** and keep **tcl/tk and IDLE** selected.
2. [Download the project ZIP](https://github.com/abl241/easy-dlp/archive/refs/heads/main.zip), unzip it, and double-click **Open easy-dlp.bat**. If Windows SmartScreen appears, choose **More info → Run anyway**.
3. Wait for first-launch setup to finish. FFmpeg is installed automatically. If setup is interrupted, run the file again to resume.

The Music app integration and live microphone/computer-audio identification are macOS features. File and YouTube-link identification are available on other platforms.

</details>

<details>
<summary><strong>Linux setup</strong></summary>

Run the same one-line installer in a terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/abl241/easy-dlp/main/install.sh | bash
```

Then start the app with `~/easy-dlp/run.sh`. Python and FFmpeg are set up automatically. If the window fails to open, install your distribution's Tk libraries (Ubuntu/Debian: `sudo apt install python3-tk`).

</details>

### Your first download

1. Open **Music** in the sidebar.
2. Type a song or artist, or paste a YouTube link, then choose **Search**.
3. Use **▶** to hear a preview. Choose **Download** beside the recording you want.
4. Find the finished MP3 in your **Music** folder. Change save locations in **Settings**.

Use content you own or have permission to download.

## How to use it

### Music and imported playlists

The Music search box accepts searches, YouTube links, and Spotify links. For several links, choose **Import links**, paste one link per line from the same service, and choose **Import tracks**. Importing builds a review list; it does not immediately download everything.

For Spotify imports, use **Match on YouTube** when prompted, review the matches, and then download. Use **Change** in a track's controls to pick a different recording. **Download all** starts a batch; **Downloads**, **Recent**, and the bottom activity panel show its progress.

**Previews:** Music search and imported tracks normally play a short Apple catalog sample. To check the actual YouTube recording, right-click (Control-click on Mac) **▶** and choose **Play selected YouTube source**. Catalog samples may differ from the selected upload. Use **Open link** to listen in your browser.

**On Mac:** enable **Add to Apple Music** to import completed songs into the Music app. The optional **Apple Music only** setting deletes the output-folder MP3 after import; keep Music's **Copy files to Music Media folder when adding to library** enabled if you use it.

### Identify a song

Open **Identify**, choose an audio file or **YouTube link**, and select **Identify song**. When a song is recognized, choose **Find similar** to explore related tracks.

On macOS, choose **Microphone** or **Computer audio**, then **Listen**. Recording lasts up to 20 seconds; **Stop & identify** finishes early and **Cancel** discards it. Computer audio needs macOS 13 or newer. macOS may ask for recording permissions when you first use these features.

Temporary recordings are removed after recognition. Identification sends an audio fingerprint to Shazam through ShazamIO; it does not change your original file or its tags. Recognition and recommendations depend on an unofficial service and may not always return a result.

### Find music from your playlists

Open **Playlists** to browse playlists from the macOS Music app, or choose **Import playlist XML…** for an exported Music library/playlist file. Select a playlist, filter its tracks, and choose **Recommend for playlist**. Select a song to explore its related tracks instead.

Playlist recommendations combine suggestions from up to eight songs spread across the playlist, remove existing songs and duplicates, and show which tracks inspired each suggestion. They are based on that playlist, not your complete listening history. Reading playlists does not modify them.

Suggested songs offer previews and links. **Download…** takes you to Music to review a YouTube match before downloading the full recording. A disabled preview button means no catalog sample is available.

### Save videos

Open **Video**, search or paste a YouTube link, and choose your formats: **Audio (MP3)**, **Video (MP4)**, and/or **Thumbnail (JPG)**. Download an individual result or use **Download all**. Defaults save audio to **Music**, video to **Movies**, and thumbnails to **Pictures**; use **Output folders…** to change them.

## Need help?

- **macOS says it can't verify the developer:** see step 3 of *install from the ZIP* above, or use the one-command install, which doesn't trigger the warning.
- **Setup stopped partway, or an error like "No module named tkinter" / "customtkinter":** open easy-dlp again; setup resumes automatically. If that doesn't fix it, rebuild the environment from scratch in Terminal: `~/easy-dlp/run.sh --reset` (or `./run.sh --reset` from the project folder). `./run.sh --doctor` prints setup diagnostics.
- **Updating:** re-run the install command. If you installed from the ZIP, download the latest ZIP over the old folder; new packages install automatically on next launch. On Windows, run `.venv\Scripts\python.exe -m pip install --upgrade -r requirements.txt`.
- **A song is the wrong version:** use **Change** to choose another YouTube match. Preview the selected source to check live, studio, or alternate recordings.
- **YouTube asks you to sign in:** Settings accepts an optional Netscape-format cookies file. Cookies contain login information; keep them private and never commit or share them.
- **Recording or Music access fails on Mac:** check **System Settings → Privacy & Security** for Microphone, Screen & System Audio Recording, or Automation access as appropriate. The app may appear as Python or Terminal in those lists. Restart after changing permissions.
- **No artwork, lyrics, preview, or recommendations:** availability varies by song and service. Missing metadata does not mean your downloaded audio is broken.

## Engineering highlights

Built by **Alex Lee**, easy-dlp brings desktop UI, media processing, external service integration, and background scheduling together in one application. The implementation emphasizes a responsive interface and explicit control over matching, downloading, and recording.

- **Responsive desktop UI:** CustomTkinter sidebar navigation retains page state; background jobs report progress through an event queue. Shared song tables, a collapsible activity panel, and paginated playlist views keep larger collections manageable.
- **Concurrent media pipeline:** bounded matching and download workers hand completed audio to a separate tagging pool. Output filenames stay reserved through tagging/import to avoid collisions. Cancellation, rate-limit backoff, and per-stage timing are part of the job lifecycle.
- **Metadata and matching:** artist, title, and duration comparisons help select catalog metadata and YouTube recordings. Mutagen writes ID3 tags and embedded artwork; cached catalog lookups reduce repeated requests.
- **Native macOS integration:** AppleScript connects to the Music library; AVFoundation and ScreenCaptureKit support explicitly started, time-limited audio capture. Temporary preview and recognition files are cleaned up after use.
- **Explainable recommendations:** playlist suggestions combine related-track results from sampled songs, exclude existing tracks, and retain source-song attribution. Local Music identifiers are kept separate from online catalog identifiers.
- **Regression coverage:** tests cover job scheduling, imports, matching/discovery, audio capture, previews, playlist artwork, and native UI behavior. Offline scheduling benchmarks separate concurrency improvements from real network performance.

**Stack:** Python 3.10+, CustomTkinter/Tk, yt-dlp, FFmpeg, Pillow, Mutagen, ShazamIO, SpotifyScraper, and macOS framework bindings.

See [pipeline design and benchmark methodology](docs/PERFORMANCE.md) and [UI architecture notes](docs/UI_OVERHAUL.md) for implementation details. More work by Alex: [GitHub profile](https://github.com/abl241).

## Development

```sh
git clone https://github.com/abl241/easy-dlp.git
cd easy-dlp
./run.sh            # sets up .venv (Python, packages, ffmpeg) and launches
```

`run.sh` uses [uv](https://docs.astral.sh/uv/) (downloaded into `.tools/`) to fetch a standalone Python 3.12 with tkinter, so no system Python is needed. A system FFmpeg on PATH is preferred; otherwise the static binary from `imageio-ffmpeg` is used. `requirements.txt` also installs the JavaScript runtime/helper packages used by yt-dlp. Activate the environment with `source .venv/bin/activate` (Windows: `.venv\Scripts\activate`) to run tests.

Run the suite with a graphical desktop session (native UI tests create windows):

```sh
python -m unittest discover -s tests
```

Run the offline pipeline regressions and simulated scheduling benchmark:

```sh
python -m unittest discover -s tests -p 'test_*performance.py' -v
python scripts/benchmark_pipeline.py
```

Main code areas: `gui.py` and `ui.py` for the desktop shell; `jobs.py` and `downloader.py` for background work; `metadata/` for tagging; `discovery.py`, `recommendations.py`, and `playlists.py` for discovery; `capture.py` and `preview.py` for audio input/playback. These live under [`ytdlp_app/`](ytdlp_app/).

## Project status and license

Personal-use project under active development. macOS is the primary development environment; Windows and Linux launchers are included, but native Apple integrations are macOS-only. The app relies on third-party services whose availability can change.

Dependencies retain their own licenses: [yt-dlp](https://github.com/yt-dlp/yt-dlp/blob/master/LICENSE) uses the Unlicense; FFmpeg licensing depends on the build. See each dependency for its terms.

Similar-song results render in small batches to keep scrolling and clicks responsive. Successful lookups are cached for five minutes (up to 128 seeds); repeat visits reuse the results. Incoming discovery artwork is resized to the 48-pixel display size before updating both themes.

Right-click or Control-click **Find similar** for **Identify audio, then find similar**. This recognizes the local audio file when available, otherwise a supplied catalog sample or a matched YouTube source, then uses the recognized Shazam ID. Recommendation browser links are under **⋯**: Apple Music, Shazam, and YouTube. YouTube opens the matched download source when available, otherwise a song search.


On macOS, **⋯ → Download to playlist → [playlist]** is available on recommendations, identified songs, Music search song rows, matched imported tracks, and the Music results toolbar (all displayed individual songs). It downloads and tags the song, then adds the local file to the chosen existing Music playlist without leaving the current page. Playlist names load in the background; use **Refresh playlists…** inside the submenu to update them. Smart playlists, library views, folders, and XML-only snapshots are excluded. Targets use persistent IDs, so similarly named playlists stay distinct. A playlist import failure marks the job failed and keeps the downloaded file. Playlist-targeted imports retain the local copy even with Apple Music only enabled, since Music can reference the original file depending on its copy preference.

The top of Music downloads and Playlists has an independent **Add to playlist** dropdown, initially **None**. Select a destination once to apply it to subsequent Download/Download all actions in that section. Explicit nested-menu destinations still override it. Find Similar automatically tries audio identification once if the initial lookup fails or returns no related songs; cancellation never starts a fallback. The Terminal-close helper runs detached from the launcher’s terminal session so it does not mistake itself for an active terminal job.
