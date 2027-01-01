# Apollo 13

Fly the rescue from the oxygen tank explosion through splashdown. In the local build, open
`build/macos/Apollo 13.app` on a Mac or `build/windows/Apollo13.exe` on Windows. The exported
games run offline. For a fresh checkout, follow the Godot instructions below.

## Play

- **Crew challenge** goes straight into six hands-on tasks. Battery capacities, switch order,
  the parts tray and flight disturbances vary between runs. Try to beat your best out of 600.
- **Begin mission** follows the original transmissions, photographs and five decisions.
  Fly the six tasks along the way. Decisions affect crew health, resources and the timeline.
  Task scores reflect your own performance and appear separately in the debrief.
- **Flight training** lets you practice one task. Select a row or press 1–6.
- **Explore 3D** opens a free camera over the actual flight model. Drag to orbit, scroll
  to zoom and double-click to reset. Use the arrows or 1–4 for preset views. Space toggles
  the damaged panel. V and Esc return to the menu.
- **Controls** lets a presenter switch off interactive crew tasks for a group vote.

The game saves your best station and challenge scores locally in Godot’s
`user://flight_records.cfg`. Skipped stations earn zero for the run.

| Station | How to play |
|---|---|
| Power Aquarius | Turn off optional loads and split the required circuits between batteries. Click or drag the switches, or press a row number to cycle. Enter confirms and Backspace resets the switches. |
| Return burn | Set 40% with the slider or up/down keys. Press Space to ignite. Follow the move to full thrust, then cut with Space at zero. |
| Build the mailbox | Click, drag or use 1–6 to fit each part. Backspace undoes a step. |
| Manual correction | Use WASD, arrows or the stick. Steer the dot on Earth into the ring. Use Space to ignite and cut. Small corrections work best. |
| Restart Odyssey | Balance the larger set of entry circuits. Overloaded batteries trip more quickly here. |
| Atmospheric entry | Start with Space. Use A/D, left/right or hold either half of the screen to bank. Keep the diamond in the teal band and aim to finish close to the target. |

The burns, circuit loads and reentry guidance are simplified gameplay models. The history
comparison uses the crew simulation described in [the spec](SPEC.md). See the
[asset credits](assets/SOURCES.md) for imagery, recordings and the original game soundtrack.

## What you need

- **Godot 4.7.2**, the standard version (not .NET). Older versions are on Godot's download archive,
  https://godotengine.org/download/archive/
- **Godot export templates** for macOS or Windows on the build machine. Install them once from
  the editor: Editor > Manage Export Templates > Download and Install.

## macOS

Godot lives at `/Applications/Godot.app`. Add this alias to `~/.zshrc` once, then open a new
terminal:

```sh
alias godot="/Applications/Godot.app/Contents/MacOS/Godot"
```

Run these from the repository folder:

```sh
godot --path .                                    # play the game
godot -e --path .                                 # open the editor
godot --headless --import --path .                # import new images or audio after a pull
godot --headless --path . --quit                  # quick check: loads the project, reports script errors
godot --headless --path . --script res://tests/run_tests.gd     # simulation tests
godot --headless --path . --script res://tests/play_mission.gd  # playthrough and controls
echo $?                                           # 0 means every test passed
```

Build either platform with the matching 4.7.2 templates.

```sh
mkdir -p build/macos build/windows
godot --headless --path . --export-release "macOS" "build/macos/Apollo 13.app"
godot --headless --path . --export-release "Windows Desktop" build/windows/Apollo13.exe
```

## Windows

Download the Windows zip for 4.7.2 and unzip it to `C:\Godot`. It holds two programs:
`Godot_v4.7.2-stable_win64.exe` opens windows, and `Godot_v4.7.2-stable_win64_console.exe` also
prints output to the terminal, so use the console one for commands.

Use **Command Prompt** (cmd). PowerShell can swallow the `--` that comes before the game's own
options; if you use PowerShell anyway, write `++` instead of `--`.

Set a shortcut for the session, then run these from the repository folder:

```bat
set GODOT=C:\Godot\Godot_v4.7.2-stable_win64_console.exe

rem Play the game
%GODOT% --path .

rem Open the editor
%GODOT% -e --path .

rem Import new images or audio after a pull
%GODOT% --headless --import --path .

rem Quick check: loads the project, reports script errors
%GODOT% --headless --path . --quit

rem Run the tests; 0 means every test passed
%GODOT% --headless --path . --script res://tests/run_tests.gd
echo %ERRORLEVEL%
```

Build the `.exe` on Windows (needs the export templates there too):

```bat
mkdir build\windows
%GODOT% --headless --path . --export-release "Windows Desktop" build\windows\Apollo13.exe
```

### Running the built game on the Windows laptop

The export embeds everything in one file, `build\windows\Apollo13.exe`; copy it over and
double-click it. Godot isn't needed on that laptop.

- The `.exe` is unsigned, so Windows SmartScreen may warn. Click **More info**, then **Run anyway**.
- Plug the laptop into power. If it has two graphics chips, set `Apollo13.exe` to **High
  performance** in Settings > System > Display > Graphics.
- The options below work on the built game too, after `--`:

```bat
Apollo13.exe -- --autoplay
```

## Mission controls

Drag to look around the cabin. Scroll to zoom and double-click to recenter. Click a portrait
to focus a crew member. The in-flight buttons also control the camera, map, pause and skip.


| Key | What it does |
|---|---|
| A / B | Enter the room's vote |
| P / Esc | Pause or resume |
| C | Cycle cabin cameras during a coast |
| Tab | Pause the coast to inspect the flight map, then return |
| N | Fly to the next task or scene during a coast |
| V | Open or close the spacecraft viewer from the menu |
| Space or → | Next, or skip a scene; during a fast-forward it pauses, and while paused it carries on |
| Enter | Show every scorecard row at once |
| 1 / 2 / 3 | Focus Lovell / Swigert / Haise |
| M | Mute or unmute |
| S | Silence the alarm |
| H | Hide or show the sensor panel |
| F | Fullscreen |
| R | Restart (asks to confirm) |
| ` | Debug panel: jump to any moment, scrub the clock, change any value |

## Options for testing and rehearsal

Add these after `--`, on either platform, for example `godot --path . -- --jump=e3_poll`.

| Option | What it does |
|---|---|
| `--presenter` | Run with the five votes and no crew tasks |
| `--autoplay` | Plays itself with the 1970 calls and reveals the scorecard, for rehearsing or screen-recording a backup video |
| `--autoplay=abaab` | The same, with your own picks, one letter per vote |
| `--jump=e3_poll` | Start at a moment: `intro`, `e1_cutscene`, `e1_poll`, `e1_timeskip`, and so on to `e5_poll`, then `reentry`, `scorecard` |
| `--preview=explosion` | Loop one outside shot: `exterior`, `explosion`, `lifeboat`, `burn`, `sm_jettison`, `lm_jettison`, `plasma`, `parachute`, `splash`, `map` |
| `--debug` | Open the debug panel at start |
| `--no-hud` | Hide the sensor panel |
| `--camera=co2_panel` | Cabin camera: `front_windows`, `co2_panel`, `overhead` |
| `--outside=moon` | What the windows show: `earth`, `moon` |
| `--fx=cold` | Show one effect on its own: `live`, `co2`, `cold`, `fatigue`, `power`, `explosion` |
| `--fx-strength=0.8` | How strong that effect is, from 0 to 1 |

## Project layout

| Folder | What's in it |
|---|---|
| `data/events.json` | Events, captions, subtitles, poll text and option effects |
| `sim/` | Crew health, tuning and interactive flight dynamics |
| `game/` | The game state and the flow of the session, including the presenter keys |
| `scenes/` | The cabin, the spacecraft and the outside shots, and the on-screen panels |
| `fx/`, `audio/` | Screen effects, and the heartbeat, breathing and alarm sounds |
| `assets/` | NASA photos, mission audio and fonts |
| `tests/` | Simulation regression tests and a mouse/keyboard playthrough of the main scene |
