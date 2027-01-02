<img src="assets/ui/icon.svg" width="84" height="84" align="right" alt="SaltWind logo">

# SaltWind

English · [繁體中文](README.tw.md)

SaltWind is an offline, single-player first-person shooter built by [ZnPlay](https://github.com/ZnPlay) with AI assistance. Fight alongside four bots in Whitewell Market or turn off AI teammates to face five opponents alone. Both teams use the same difficulty setting.

**Windows and macOS** · **Traditional Chinese interface** · **Keyboard and mouse**

## Download v1.3.6

Extract the entire ZIP into a new folder. The engine and all game data are included. Keep the executable and data from the same release together. No installation or internet connection is required.

| Download | System | Launch |
|---|---|---|
| [Windows x64 · 34.56 MB](https://github.com/ZnPlay/SaltWind/releases/download/v1.3.6/SaltWind-Windows-x64.zip) | Windows 10 or 11 | Run `SaltWind.exe`. Keep `SaltWind.pck` beside it. |
| [macOS Universal 2 · 47.08 MB](https://github.com/ZnPlay/SaltWind/releases/download/v1.3.6/SaltWind-macOS-Universal.zip) | macOS 13 or later, Apple Silicon or Intel | Open `SaltWind.app`. |

[SHA-256 checksums](https://github.com/ZnPlay/SaltWind/releases/download/v1.3.6/SHA256SUMS.txt) · [Release notes](https://github.com/ZnPlay/SaltWind/releases/tag/v1.3.6) · [Source code](#run-from-source)

The Windows executable is unsigned. The macOS app has an ad hoc signature and has not been notarized by Apple. If your system blocks the app, you can [run the project in Godot](#run-from-source).

## Play your first match

1. Select the top button on the main menu. On the setup panel, the first row lets you pick Team Deathmatch, Demolition or Hostage Rescue, from left to right. The next row lets you join CT (left) or T (right). Press **開始** at the bottom of the panel to start.
2. During the three-second countdown, press **1** for the AR-30 rifle or **2** for the SR-5 sniper rifle with a 10× scope. You can choose again before each round or respawn.
3. The gold arrow on the radar marks your position. Dots mark your teammates. Tan areas are buildings you can enter. Look for gaps along their edges for doors and stair markings for upper floors. The label under the radar shows your location.

### Finding a route through Whitewell

All three modes share **24 accessible buildings**, including **nine with a second floor**. Each has at least two street doors. Look for striped awnings and painted door frames. Enter through the sales floor of the spice shop and follow the counter to the staff room, or cut through an apartment past its kitchen and dining area. The clinic has a reception desk, a treatment room and an upstairs ward.

- **Team Deathmatch** · Cross between streets indoors. Watch your back at the second exit.
- **Demolition** · All six potential sites have a nearby window overlooking part of the objective. Stand up to look over the sill and crouch to break the sightline.
- **Hostage Rescue** · The hostage starts in one of 16 rooms across 10 buildings, at least 40 m from the edge of the CT spawn area. Check the floor on the HUD before choosing an entrance.

### Choosing a difficulty

The five buttons run from **Easy** on the left to **Authority** on the right. Use the button beside the map name to toggle AI teammates. Both teams use the same health and weapon rules.

| Setting | What to expect |
|---|---|
| Easy | Slower reactions, short memory and wide aiming errors. |
| Medium | More consistent aim and better recoil control. |
| Hard | Bots share sightings, split up and lead moving targets. |
| Expert | Bots flank through buildings, hold windows and reinforce objectives. |
| Authority | The fastest reactions, most precise sound cues and strongest recoil control. Teams cover different entrances and anticipate escape routes. |

Walls reduce how well bots hear. A sound or a teammate's report can make a bot turn to investigate. It still needs visual contact to fire.

### Winning a match

| Mode | Objective |
|---|---|
| **Team Deathmatch** | The first team to reach 50 kills wins. If time runs out after eight minutes, the higher score wins. Equal scores mean a draw. You respawn after three seconds. |
| **Demolition** | Win five rounds. You have one life per round. Check the radar during the countdown. Each round opens one of three A sites in the north and one of three B sites in the south. |
| **Hostage Rescue** | Win five rounds. You have one life per round. CT must extract the hostage within **five minutes**, even after eliminating every guard. T wins if time runs out or all CT players fall. |

In Hostage Rescue, **T** starts in the same room as the blindfolded hostage. If all guards fall, their view switches to the hostage and then to the escort. The clock keeps running.

As **CT**, follow **H** to the building and floor shown on your HUD. Stop within 1.65 m with a clear view and hold **G** for two seconds. Carrying the hostage halves your movement speed, including when sprinting or crouching. Reach the **+** circle at the eastern CT spawn (4 m radius) to win. If the carrier dies, the hostage returns to the original room.

**Keep the hostage alive.** The hostage starts each round with 100 HP. Gunfire and knife strikes from either team can injure the hostage, even during an escort. Health carries over if the carrier dies. The team that deals the fatal hit loses the round, even if a bot fired the shot or the escort reached safety on the same tick.

In Demolition, the **attackers (T)** have **three minutes** to plant the bomb. Stand still inside either circle and hold **G** for three seconds. The **defenders (CT)** then have **60 seconds** to defuse it. Follow the marker to the bomb, get within 1.6 m and hold **G** for five seconds. The bomb explodes only when the countdown reaches zero. Eliminating all defenders ends the round immediately without a blast.

Hip fire works well at close range. Aiming down sights still gives the tightest grouping. The SR-5 kicks up the most per shot, followed by the P-12 and AR-30. Fire the AR-30 in short bursts to manage its rise.

The rush of air fades over **five seconds** after your last shot. Listen for the sharp crack and cycling action of the AR-30, the deeper boom and bolt of the SR-5, or the short pop and snapping slide of the P-12. Reflections arrive quickly indoors and linger in the streets. A sharp crack to one side tells you an incoming round passed close by. The defusal chime plays only when CT defuses a bomb in Demolition.

### Default controls

You can lean while standing, crouching or aiming down sights. Leaning exposes your head and part of your torso. A nearby wall limits how far you can reach. Sprinting, jumping, interacting, picking up gear or carrying the hostage brings you back to center.

**Lean toggles by default.** Tap Q to lean left or E to lean right. Tap the same key to center or the other key to switch sides. For hold-to-lean, go to **設定 → 開鏡與歪頭 → 歪頭方式**, select **按住歪頭** and apply with **套用設定**. In hold mode, release the key or hold both keys to center. Aiming and leaning have separate settings.

| Action | Input |
|---|---|
| Move and look | W A S D and mouse |
| Lean left or right | Tap Q or E. Tap the same key again to center. |
| Sprint, walk, crouch, jump | W + Shift, hold Ctrl, hold C, Space |
| Fire or use the knife, reload | Left click, R |
| Aim down sights | Hold the right mouse button. You can switch to toggle in Settings. |
| Equip primary, pistol or knife during play | 1, 2, 3 or mouse wheel |
| Swap a weapon or collect ammunition | Face the drop, stand still and hold F |
| Secure the hostage, plant or defuse | Hold G |
| Spectate a teammate in Demolition or Hostage Rescue | Left or right arrow |
| Scoreboard, pause | Hold Tab, Esc |

Drops from either team last **60 seconds** and disappear at the start of the next round. Swapping for a different primary takes **three seconds** and keeps the dropped gun's magazine and reserve. Collecting ammunition for a matching weapon takes **five seconds**. Equip the pistol to collect pistol ammunition.

### Graphics and troubleshooting

For integrated graphics, start with **Low** quality and **Auto** resolution. Low adjusts 3D resolution as frame times change while keeping the interface sharp. Medium adds light windblown sand at the edges of the screen and nearby shadows. Airborne sand fades out when you aim down sights. High adds more detailed equipment, longer shadows and 2× MSAA. All three presets use the same game rules and hit detection.

- If the default renderer fails, try `Compatibility.cmd` on Windows or `Compatibility.command` on macOS for OpenGL.
- The second main menu button opens Settings. Its tabs cover graphics, key bindings, aiming and leaning. Use the bottom-right button to apply changes.
- Find `settings.json` and `logs/godot.log` under `%APPDATA%\Godot\app_userdata\SaltWind\` on Windows or `~/Library/Application Support/Godot/app_userdata/SaltWind/` on macOS.
- The defaults are tap-to-lean, hold-to-aim, 70% ADS sensitivity, 0.120 mouse sensitivity and 50% master volume. Updates keep saved settings. To reset all controls and display settings, choose **恢復預設** and then **套用設定**.

## Run from source

Install [Godot 4.8 stable Standard](https://godotengine.org/download/archive/4.8-stable/). Download the [latest source ZIP](https://github.com/ZnPlay/SaltWind/archive/refs/heads/main.zip) or use a shallow clone to skip historical downloads.

```sh
git clone --depth 1 https://github.com/ZnPlay/SaltWind.git
cd SaltWind
godot --headless --path . --import
godot --path .
```

You can also import [project.godot](project.godot) in the editor, wait for the initial import and press **F5**. The repository includes the map, baked lighting, models, fonts and audio.

### Test and build

Use Python 3.9 or later and the official Godot 4.8 Standard editor. Install the matching export templates for local development builds. Run these commands from the repository root. Set `GODOT_BIN` to the editor executable if your shell cannot find `godot`.

| Task | Windows PowerShell | macOS or Linux |
|---|---|---|
| Import and run regression tests | `.\tools\verify.ps1 test` | `bash tools/verify.sh test` |
| Export and package both platforms | `.\tools\verify.ps1 build` | `bash tools/verify.sh build` |
| Create the source ZIP | `.\tools\verify.ps1 source` | `bash tools/verify.sh source` |

Use `all` to test and build in one run. Outputs go to `build/` and test logs to `build/reports/`. On Windows, the script saves the raw macOS export to `build/macos/SaltWind.zip`. Run the `package` step on macOS or Linux with both raw exports to preserve Unix permissions in the final macOS ZIP.

For a longer balance test, run [the match simulator](tools/matches.py) with `python3 tools/matches.py --workers 4 --resume`. It runs 570 matches (190 per mode) and saves the results in `build/reports/matches/`. Each mode includes 30 matches at equal difficulty and 80 pairs in which adjacent difficulty levels swap sides using the same seed.

### GitHub Actions

Release ZIPs use [custom Godot 4.8 templates](tools/templates.py) and [lossless packing](tools/players.py). The workflow builds in a temporary project, checks decoded assets against a standard export, and enforces limits on download and extracted sizes. The source project and local builds still work with the official editor and templates. Always pair a release PCK with its matching runtime.

Run [Build and release SaltWind](https://github.com/ZnPlay/SaltWind/actions/workflows/release.yml) manually on `main` for a test build. The `SaltWind-players` artifact contains the two player ZIPs and `SHA256SUMS.txt` for seven days. Manual runs leave releases and tags untouched.

Select `compare_templates` to compare the official and compact runtimes on each runner. The headless test checks that shots, hits, route timings and round results match. It records the time for 7,200 simulation steps after a 1,800-step warm-up. Use the graphics benchmark below to measure frame rates.

For a release, update the version in `project.godot` and both export presets, update the guides and report links, then push the matching `vX.Y.Z` tag. The workflow runs the regression suite, checks the game data and launches the players headlessly on Windows x64 and both Mac architectures. After publication it downloads all three files anonymously and compares them with the tested files before retiring older stable releases and tags. The workflow retains up to two stable releases and their tags.

Use [Check SaltWind players](https://github.com/ZnPlay/SaltWind/actions/workflows/players.yml) with a published tag to verify downloads, checksums, macOS signatures and main scene loading again.

### Performance testing

Native Windows and macOS performance is still unverified across all three presets. To measure a build, connect the computer to power and keep the game in the foreground. Run `.\tools\benchmark.ps1 -Matrix` on Windows or `bash tools/benchmark.sh matrix` on macOS. Each script runs all three modes three times per preset (27 runs) and prints the report directory. Use [check_frames.py](tools/check_frames.py) to validate the results against the [hardware targets in the performance report](docs/v1.3.6.md#實機驗收標準).

### Release report (Traditional Chinese)

| Version | Development and testing | Gameplay and rendering |
|---|---|---|
| [v1.3.6](https://github.com/ZnPlay/SaltWind/releases/tag/v1.3.6) | [Changes](docs/v1.3.6.md#更新紀錄) · [Checks](docs/v1.3.6.md#回歸測試) · [Performance](docs/v1.3.6.md#效能) | [Match results](docs/v1.3.6.md#對戰平衡) · [Visuals and audio](docs/v1.3.6.md#畫面與音效) |

[Asset build guide (Traditional Chinese)](docs/ART.md) · [Asset credits](assets/SOURCES.csv) · [Third-party licenses](assets/licenses/)
