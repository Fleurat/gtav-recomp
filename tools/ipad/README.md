# iPad helpers

Scripts and notes for running the v0.5.0 iOS build on your own iPad (used on an iPad Pro 11-inch
M4). They hold no game data: no disc files, generated code, game libraries, shaders, IPA, saves or
artwork. Build the IPA with the normal setup app from your own discs.

## Re-sign and install

```bash
IPAD_UDID=<hardware UDID> ./resign_install.sh /path/to/GTAV.ipa /path/to/your-icon.icns
```

- The icon is optional. `ICON_BG="1 1 1"` gives it a white background instead of near black.
- A free Apple ID profile lasts 7 days. After it lapses, run `new_profile.sh`, then this again.
- Installing over the app keeps game data and saves. Deleting the app erases them.
- A different team ID (for example after joining the paid program) may not install over the old app.
- Installing works over Wi-Fi once the iPad is paired with the Mac.

## Full screen without stretching

On this branch the app does it itself: on an iPad it has the game draw its own 4:3 mode and fills
the screen width with it, trimming a little off the top and bottom. `--gtav_ipad_full_screen=false`
turns that off. This takes effect only in an iOS app built from this source; it has not been built
or run on a device yet.

The released v0.5.0 app needs `fill_screen.py` instead (run by `resign_install.sh`), which changes
four instructions of its binary, plus the two `video_mode` lines below. It refuses any other binary.

## Settings

`Documents/args.txt` in the app. Never repeat an option the bundled `args.txt` already sets, or the
launch options fail to parse.

```text
--mnk_mode=true
--gtav_native_hold_max_ms=0
--gtav_native_warm_gate_s=0
--gtav_native_hold_lost_frames=false
--gtav_native_warm_keep_runs=0
--gtav_native_render_scale=1.25
--video_mode_width=1024
--video_mode_height=770
```

`Documents/gtav_settings.ini`: `gtav_fps_limit=30`. The in-game menu rewrites this file, so read it
before editing. Both files are read when the game starts.

Seen on the M4 iPad Pro:

- Render scale 1.5 left the right third of the screen black. At 1.51 the whole screen sometimes
  flashed black (cause not found). 1.25 had neither problem.
- Frame caps from 56 to 64 make the game run fast.
- The three `hold`/`warm` lines stop the "Preparing shaders" pauses; objects can pop in instead.

## Xbox 360 saves

```bash
python3 convert_saves.py <folder with SGTA5* packages> <output folder>
```

Copy `<output folder>/B13EBABEBABEBABE` into `Documents/data/user/` in the app. To back up saves,
copy that same folder off the iPad; the rest of `data/user` is several GB of installed game content.
