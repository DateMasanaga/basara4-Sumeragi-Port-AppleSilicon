# Audio in Basara 4 PC

Game audio is produced by the software Ngs2 sound graph in this port's runtime: voice samplers
(PCM16, float, ATRAC9 via LibAtrac9), submixers that invoke the game's effect callbacks, and a
masterer that sends the output to AudioOut. Reverb, EQ, and filters are not implemented yet
(see `NOTICE.md`).

## Audio Options in the Launcher

| Option | Effect |
|---|---|
| **Tracer** | A single checkbox for render trace, F11 captures, and audio logging. The audio log records audio events to `user/audio_debug.log` (up to 64 MB; the previous session's log is kept as `audio_debug.previous.log`) and logs every **F11** press as a timestamp marker aligned with the render trace. Audio level summaries are recorded per second for the entire session, with higher detail around each F11 press. The **Open audio log** button opens it (for your own reading). |
| **+ WAV capture (developers, up to 3 GB)** | Only enable if requested by a developer; requires Tracer. Records the final mix and each long sound uncompressed to `user/audio_wav/` (about 70 MB per minute, up to 3 GB). Applies for a single launch, then automatically disables itself. WAV recordings are never included in the report zip. |

Turn on Tracer when investigating an audio issue, and turn it off again once you are done. `user/audio_wav/` is not removed by automatic cleanup: when the launcher opens, it offers to delete large old recordings (over 50 MB, defaulting to No), and starting a new WAV session replaces the previous recording. Delete the folder manually when you no longer need it.

## Reporting Audio Issues

Follow the [bug reporting guide](BUG-SCAN-GUIDE.md): enable **Tracer**, play until the audio issue occurs, press **F11** at that moment, close the game with **Stop game**, then press **Report** and send **only the zip file**. Raw files in `user/` (including `audio_debug.log`) are not redacted, so do not send them. For audio issues, also mention:

- what you heard: missing music, repeated or cut-off dialogue, stuttering audio, overly loud or distorted sound, audio only on one side, or audio out of sync with video;
- the time it happened and where (stage, cutscene, menu);
- the audio device used (speakers, headset, HDMI) and its channel count if known (stereo or 5.1/7.1).
