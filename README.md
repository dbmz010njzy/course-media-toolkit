# Course Media Toolkit

Small, practical tools for preparing long course recordings for study:
lossless video splitting on Windows and a dependency-free SRT subtitle checker.

## Why

Long lessons are easier to transcribe, subtitle, and review in short parts.
Re-encoding wastes time and quality, so the PowerShell scripts use FFmpeg
stream copy (`-c copy`). The SRT checker catches common timing and formatting
problems before subtitles are loaded into a player or editor.

## Tools

### 1. Split videos into equal parts (Windows)

`scripts/split_every_10min.ps1` splits every `.mp4`, `.mkv`, and `.mov` file
in the script folder into 10-minute parts under `output/`, without
re-encoding. Originals are untouched.

```powershell
.\scripts\split_every_10min.ps1
```

Edit `$segmentSeconds` in the script to change the part length
(`600` = 10 minutes, `900` = 15 minutes). FFmpeg must be on `PATH`, or set
`$ffmpeg` to the full path of `ffmpeg.exe` (for example the copy bundled
with LosslessCut).

> Stream-copy cuts land on the nearest keyframe, so a part may start a
> fraction of a second early or late. Use a frame-accurate editor when an
> exact frame matters.

### 2. Cut specific ranges from a CSV (Windows)

Copy `examples/cuts.csv` next to `scripts/cut_course_videos.ps1`, list one
range per row, and run:

```powershell
.\scripts\cut_course_videos.ps1
```

```csv
File,Start,End,Output
Lesson01.mp4,00:00:00,00:10:00,Lesson01_part01.mp4
Lesson01.mp4,00:10:00,00:25:30,Lesson01_part02.mp4
```

### 3. Check an SRT file (Python 3, no dependencies)

```bash
python3 scripts/srt_check.py subtitles.srt
python3 scripts/srt_check.py subtitles.srt --max-line 42 --max-cps 20
```

Reports, with entry numbers:

- malformed or out-of-order numbering and timestamps
- overlapping entries and non-positive durations
- entries longer than 6 seconds or shorter than 0.5 seconds
- lines longer than the limit (default 42 characters)
- more than two lines per entry
- reading speed above the limit (default 20 characters per second)

Exit code is `0` when no problems are found and `1` otherwise, so it can be
used in scripts and CI.

## Tests

```bash
python3 -m unittest discover -s tests -v
```

## Roadmap

- Optional JSON output for `srt_check.py`
- Glossary-based terminology check for domain subtitles
- Cross-platform shell versions of the splitting scripts

## License

MIT — see [LICENSE](LICENSE).
