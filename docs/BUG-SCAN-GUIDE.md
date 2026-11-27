# Bug Reporting Guide

This guide is for players who encounter an issue (audio, graphics, freeze, crash, controls) and want
to report it. It covers what to note down, how to create the report zip (the only file you should
send), and how to enable Tracer for graphics or audio issues.

## 1. Note When the Issue Occurs

One line per incident is enough:

```
Time  Where (menu / stage / cutscene / dialogue)  What you saw or heard  How long      Recovered on its own?
21:15 stage 3, opening cutscene                   music cut out          until the end no
```

- Describe the **symptom**, not a guess at the cause.
- Wall-clock time helps match the symptom with entries in the zip logs.
- When finished, close the game normally: via the in-game quit menu, the window close button, or **Stop game** in the launcher. Do not kill it via Task Manager / Force Quit. The game only writes the end of its logs when closed normally.
- If the game **stops responding** (hangs): note the time and location first, then close it.

## 2. Note Your Settings and Hardware

The report zip already includes your system specs and launcher settings. Only include in your post what is not automatically captured:

- Launcher version (shown in the launcher, e.g. `v1.0.9`).
- Whether the issue happens constantly, occasionally, or always in the same spot.
- The audio device used (speakers, headset, HDMI) for audio issues.

## 3. What to Send: ONLY the Zip

There are two ways to create the zip. Both save it to `user/reports/` and reveal it in your file manager, and the **Open Discord** button opens the bug-reports channel where you can drag the zip into your post. Nothing is uploaded automatically.

- **Game crash:** press **Save report** in the window that appears.
- **Game did not crash, but has an issue (graphics, audio, hang, controls):** close the game, then press **Report** in the launcher. A small window asks "What did you see, and what did you press?"; a few words (up to 1000 characters, optional) help a lot. For graphics or audio issues, enable **Tracer** first (Section 4).

Contents of the zip: system specs, settings, the session logs with account and folder names redacted, and the render trace summary; with Tracer enabled, it also includes the full render trace, audio log, and F11 captures. The zip never includes crash dumps (`.dmp`) or WAV recordings, only files from that session, and stays under 9 MB (anything that does not fit is noted in `report.txt` inside the zip).

**Redaction has limits:** 1-2 character account or computer names in free text, names attached to letters or digits, profile names that differ from the account name, paths with spaces, and PNG image metadata are not checked. When in doubt, open the zip and search for your name before sending.

**Raw files in `user/` are NOT redacted. Do not send them**, including in posts or DMs; everything needed is already in the zip:

| File | Contents | Send? |
|---|---|---|
| `user/last_run.log` | game log (**Open log** opens it for your own reading) | no, already in the zip (redacted) |
| `user/prepare.log` | initial image preparation log | no, already in the zip (redacted) |
| `user/audio_debug.log` | Tracer audio log | no, already in the zip with Tracer |
| `user/render_traces/` and `user/captures/` | Tracer render trace and F11 captures | no, already in the zip with Tracer |
| `user/crash/*.dmp` | partial game memory dump | no, never send this |
| `user/screenshots/` (F12) | screenshots | may be attached to your post for clarity |

Never send game files (dump, `.pkg`, `eboot.bin`, or anything from `game/`) or other people's saves.

## 4. Tracer (for Graphics or Audio Issues)

Enable it in the launcher before pressing Play; it applies only to the next session.

1. Check **Tracer** (one checkbox for render trace, F11 captures, and audio log).
2. Press **PLAY** and play until the issue happens.
3. Press **F11** when the issue is visible on screen: a frame capture and state snapshot are saved, and the timestamp is recorded in the audio log. You can press it multiple times (e.g. 3-5 times at different moments).
4. Close the game normally (**Stop game**), then press **Report** and describe what you saw and pressed.

Notes:

- F11 captures inside the zip are compressed so multiple images fit within 9 MB: one or two images stay lossless; three or more reduce color precision (7, 6, or 5 bits per channel; dark gradients may lose detail). The original files in `user/captures/` are untouched. `report.txt` notes the method used for each image.
- **Automatic cleanup:** when the launcher opens, Tracer files (F11 captures and trace folders) from sessions older than the last 20 sessions are deleted. All 20 sessions count, including normal sessions without Tracer. Copy any F11 captures you want to keep first. Zips in `user/reports/` are also limited to the last 20.
- The **Open audio log**, **Open render log**, and **Open captures** buttons let you inspect the results yourself.
- Turn Tracer off again when done: recording uses disk space and a small amount of performance.
- **+ WAV capture (developers, up to 3 GB)** is only for when a developer requests it (requires Tracer). It records uncompressed game audio to `user/audio_wav/` (about 70 MB per minute, up to 3 GB), applies to a single session, and is **never included in the zip**. Automatic cleanup does not touch `user/audio_wav/`: the launcher asks before deleting it (over 50 MB, defaulting to No), and starting a new WAV session replaces the previous recording. Delete the folder manually when you no longer need it.

## 5. Report Template

```
Version:              (launcher version)
Symptom (one line):
Time:                 (± 5 seconds)
Where:                (stage / cutscene / menu / dialogue)
Frequency:            once / intermittent / always in the same place
Recovered on its own: yes / no
Last worked normally: (previous version or session, if remembered)

Report zip:           (Save report or Report; zip only, no raw files from user/)
```
