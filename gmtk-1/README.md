# ChronoSlasher and Music Survival

Open [project.godot](project.godot) in Godot 4.7, let the first asset import finish, and press **F5**. The main menu has two games. **Music Survival** opens the four-beat composer. **Play → 1** opens the original countdown arena.

## Where to start

| I want to… | Open |
| --- | --- |
| Understand how the game fits together | [System guide](docs/SYSTEM.md) |
| Tune the music waves, tempo or quick edit | [Music Survival scene](prototype/loop.tscn) — select the Downbeat root in the Inspector |
| Change a note, instrument or backing track | [Instrument playback](prototype/tones.gd) and [audio assets](prototype_music/) |
| Change the music sheet or mobile controls | [Sheet](prototype/sheet.gd), [arena](prototype/arena.gd) and [layout](prototype/loop.gd) |
| Balance the original arena | [Map and spawners](screen/map1.tscn) and [player scene](screen/Gameplay/Player.tscn) |
| Playtest touch controls or spawn the classic boss | [Debug controls](DEBUG_MODE.md) |
| Test a change | [Gameplay flow test](prototype/tests/flow.gd) |

## Launch from PowerShell

After the first import, run one command from the project folder. The launcher accepts Godot on PATH or an explicit executable path.

```powershell
.\run-game.ps1 menu
.\run-game.ps1 music
.\run-game.ps1 classic
.\run-game.ps1 test
.\run-game.ps1 test -Godot 'C:\Tools\Godot_v4.7-stable_win64.exe'
```

The direct arena shortcuts skip menu navigation. The test starts at the main menu, exercises desktop and touch input, prints its failure count and returns an exit code.
