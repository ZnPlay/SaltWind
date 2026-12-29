<img src="assets/ui/icon.svg" width="84" height="84" align="right" alt="Saltwind logo">

# Saltwind

English · [繁體中文](README.tw.md)

Saltwind is an offline, single-player first-person shooter built by [ZnPlay](https://github.com/ZnPlay) with AI assistance. Fight alongside four bots in Whitewell Market or turn off AI teammates to face five opponents alone. Both teams use the same difficulty setting.

**Windows and macOS** · **Traditional Chinese interface** · **Keyboard and mouse**

## Download v1.2.1

Extract the entire ZIP into a new folder. The game includes the engine and runs offline.

| Download | System | Launch |
|---|---|---|
| [Windows x64 · 68.0 MB](https://raw.githubusercontent.com/ZnPlay/SaltWind/0e91f3abdef6fc9bc3568fe06be53915400df12d/players/v1.2.1/Saltwind-Windows-x64.zip) | Windows 10 or 11 | Run `Saltwind.exe`. Keep `Saltwind.pck` beside it. |
| [macOS Universal 2 · 89.3 MB](https://raw.githubusercontent.com/ZnPlay/SaltWind/0e91f3abdef6fc9bc3568fe06be53915400df12d/players/v1.2.1/Saltwind-macOS-Universal.zip) | macOS 13 or later, Apple Silicon or Intel | Open `Saltwind.app`. |

[SHA-256 checksums](https://raw.githubusercontent.com/ZnPlay/SaltWind/0e91f3abdef6fc9bc3568fe06be53915400df12d/players/v1.2.1/SHA256SUMS.txt) · [Release notes](https://github.com/ZnPlay/SaltWind/releases/tag/v1.2.1) · [Browse downloads on GitHub](https://github.com/ZnPlay/SaltWind/tree/0e91f3abdef6fc9bc3568fe06be53915400df12d/players/v1.2.1) · [Source code](#run-from-source)

The Windows executable is unsigned. The macOS app has an ad hoc signature and has not been notarized by Apple. If your system blocks the app, you can [run the project in Godot](#run-from-source).

## Play your first match

1. Select the top button on the main menu. On the setup panel, the first row lets you pick Team Deathmatch (left) or Demolition (right). The next row lets you join CT (left) or T (right). Press the bottom-right button to start.
2. During the three-second countdown, press **1** for the AR-30 rifle or **2** for the SR-5 sniper rifle with a 10× scope. You can choose again before each round or respawn.
3. The gold arrow on the radar marks your position. Dots mark your teammates. Stop moving, right-click to aim and fire short bursts to keep recoil under control.

The four difficulty buttons run from Easy to Expert, left to right. The button beside the map name toggles AI teammates.

| Mode | Objective |
|---|---|
| **Team Deathmatch** | The first team to reach 50 kills wins. If time runs out after eight minutes, the higher score wins. Equal scores mean a draw. You respawn after three seconds. |
| **Demolition** | Win five rounds. You have one life per round. Check the radar during the countdown. Each round opens one of three A sites in the north and one of three B sites in the south. |

In Demolition, the **attackers (T)** have 105 seconds to plant the bomb. Stand still inside either circle and hold **E** for three seconds. The **defenders (CT)** then have 35 seconds to defuse it. Follow the marker to the bomb, get within 1.6 m and hold **E** for five seconds.

### Default controls

| Action | Input |
|---|---|
| Move and look | W A S D and mouse |
| Sprint, walk, crouch, jump | W + Shift, hold Ctrl, hold C, Space |
| Fire or use the knife, reload | Left click, R |
| Aim down sights | Right click to toggle. Hold mode is available in Settings. |
| Equip primary, pistol or knife during play | 1, 2, 3 or mouse wheel |
| Swap a weapon or collect ammunition | Face the drop, stand still and hold F |
| Plant or defuse | Hold E |
| Spectate a teammate after elimination in Demolition | Left or right arrow |
| Scoreboard, pause | Hold Tab, Esc |

Drops from either team last **60 seconds** and disappear at the start of the next round. Swapping for a different primary takes **three seconds** and keeps the dropped gun's magazine and reserve. Collecting ammunition for a matching weapon takes **five seconds**. Equip the pistol to collect pistol ammunition.

### Graphics and troubleshooting

For integrated graphics, start with **Low** quality and **Auto** resolution. Low adjusts 3D resolution as frame times change while keeping the interface sharp. Medium adds windblown sand and nearby shadows. High adds more detailed equipment, longer shadows and 2× MSAA. All three presets use the same game rules and hit detection.

- If the default renderer fails, try `Compatibility.cmd` on Windows or `Compatibility.command` on macOS for OpenGL.
- The second main menu button opens Settings. Its tabs cover graphics, key bindings and aiming. Use the bottom-right button to apply changes.
- Find `settings.json` and `logs/godot.log` under `%APPDATA%\Godot\app_userdata\Saltwind\` on Windows or `~/Library/Application Support/Godot/app_userdata/Saltwind/` on macOS.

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

Use Python 3.9 or later and the official Godot 4.8 Standard editor. Install the matching export templates for builds. Run these commands from the repository root. Set `GODOT_BIN` to the editor executable if your shell cannot find `godot`.

| Task | Windows PowerShell | macOS or Linux |
|---|---|---|
| Import and run regression tests | `.\tools\verify.ps1 test` | `bash tools/verify.sh test` |
| Export and package both platforms | `.\tools\verify.ps1 build` | `bash tools/verify.sh build` |
| Create the source ZIP | `.\tools\verify.ps1 source` | `bash tools/verify.sh source` |

Use `all` to test and build in one run. Outputs go to `build/` and test logs to `build/reports/`. On Windows, the script saves the raw macOS export to `build/macos/Saltwind.zip`. Run the `package` step on macOS or Linux with both raw exports to preserve Unix permissions in the final macOS ZIP.

For a longer balance test, run [the match simulator](tools/matches.py) with `python3 tools/matches.py --workers 4 --resume`. It runs 288 matches and saves the results in `build/reports/matches/`.

### Performance testing

Native Windows and macOS performance is still unverified across all three presets. To measure a build, connect the computer to power and keep the game in the foreground. Run `.\tools\benchmark.ps1 -Matrix` on Windows or `bash tools/benchmark.sh matrix` on macOS. Each script runs both modes three times per preset and prints the report directory. Use [check_frames.py](tools/check_frames.py) to validate the results against the hardware targets in the performance report.

### Release reports

The reports are in Traditional Chinese. Each link opens the files for that exact release.

| Version | Development and testing | Gameplay and rendering |
|---|---|---|
| [v1.2.1](https://github.com/ZnPlay/SaltWind/releases/tag/v1.2.1) | [Changes](https://github.com/ZnPlay/SaltWind/blob/v1.2.1/docs/PROGRESS.md) · [QA](https://github.com/ZnPlay/SaltWind/blob/v1.2.1/docs/QA.md) · [Performance](https://github.com/ZnPlay/SaltWind/blob/v1.2.1/docs/PERFORMANCE.md) | [Balance](https://github.com/ZnPlay/SaltWind/blob/v1.2.1/docs/BALANCE.md) · [Visuals](https://github.com/ZnPlay/SaltWind/blob/v1.2.1/docs/VISUALS.md) |
| [v1.2.0](https://github.com/ZnPlay/SaltWind/releases/tag/v1.2.0) | [Changes](https://github.com/ZnPlay/SaltWind/blob/v1.2.0/docs/PROGRESS.md) · [QA](https://github.com/ZnPlay/SaltWind/blob/v1.2.0/docs/QA.md) · [Performance](https://github.com/ZnPlay/SaltWind/blob/v1.2.0/docs/PERFORMANCE.md) | [Balance](https://github.com/ZnPlay/SaltWind/blob/v1.2.0/docs/BALANCE.md) · [Visuals](https://github.com/ZnPlay/SaltWind/blob/v1.2.0/docs/VISUALS.md) |

[Asset build guide (Traditional Chinese)](docs/ART.md) · [Asset credits](assets/SOURCES.csv) · [Third-party licenses](assets/licenses/)
