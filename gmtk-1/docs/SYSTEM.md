# How the game works

[Project home and launch commands](../README.md)

## Entry points

Godot reads the startup scene, input mappings, viewport settings and autoloads from [project.godot](../project.godot). The [menu controller](../script/menu.gd) routes Music Survival directly to the composer. Play opens level selection, which loads the classic map. Settings opens the volume screen.

## Music Survival

The [Downbeat scene](../prototype/loop.tscn) has three children. **Sheet** displays the arrangement and emits input. **Arena** moves the hero, spawns slimes, resolves shots and emits hits. **Instruments** plays note samples and percussion. The [root controller](../prototype/loop.gd) owns health, the clock, the arrangement and the current phase. This is the place to change the rules that connect sound to combat.

### Follow one beat

1. Each instrument has a four-bit mask. The lowest bit is beat 1. The starting masks are 5 for piano (beats 1 and 3) and 4 for bass (beat 3).
2. The clock advances one column every half second at 120 BPM. It uses elapsed real time so quick edit can slow enemy movement while the music keeps its pace.
3. A piano note plays the column’s pitch (C, D, E or G). During combat the arena also fires at the nearest target. A bass note pushes nearby enemies. A stacked bass doubles the piano two octaves lower and adds knockback to the shot. A solo bass plays low C.
4. The playhead advances. Moving bass from beat 3 to beat 4 turns the combined hit into a shot followed by a separate pulse. This is a quick way to test the sound, targeting, sheet and combat together.

### Compose, fight, repeat

In **Compose**, select an occupied cell and then an empty cell in its row. Preview repeats the arrangement with light percussion. **Play Wave** starts on beat 1. During combat, right-click or tap **Quick edit** to make one move. The arena runs at 22% speed for up to 4.5 seconds. A committed edit takes effect on the next bar. Closing the editor starts a five-second cooldown.

The default waves last 7, 9 and 11 bars. Between waves the player keeps their arrangement and remaining health. Finishing wave three wins the run. Three contact hits end it in defeat. Retry reloads the scene with its starting pattern. To change difficulty, select **Downbeat** in the Inspector and edit wave length, spawn interval or enemy speed for each wave.

### Audio and input

The [instrument player](../prototype/tones.gd) maps each pitch to a [WAV sample](../prototype_music/samples/). At 120 BPM, combat uses the [ten-minute backing track](../prototype_music/backing/upbeat-arena-10min.ogg). Its playback offset comes from the number of completed wave bars, so intermissions preserve the musical phrase. Other tempos use the beat-triggered percussion. The default run contains 54 seconds of combat music.

Desktop players move with WASD and dash with Space. On touch screens the [arena](../prototype/arena.gd) tracks the movement finger and the [sheet](../prototype/sheet.gd) handles other fingers independently. Landscape puts the sheet to the right of the arena. Portrait puts it below. The sheet owns button positions and tap targets. The root owns overall placement and scaling.

## Classic countdown arena

The [map](../screen/map1.tscn) assembles the player, tile layers, camera, tutorial, spawners, boss director and HUD. The [player](../script/Player.gd) reads input and aim. Its state machine switches between regular combat and dashing. The [slash weapon](../script/SlashWeapon.gd) chooses the combo animation and creates a hitbox. Desktop uses left-click to slash and holds right-click to slow time.

The player starts with 75 time units. [Countdown health](../script/State/CountdownHealth.gd) drains in real time. Hits subtract time, slow time costs extra, and collecting dropped souls restores time. The HUD listens for health changes. Reaching zero opens the loss screen.

Each [enemy spawner](../script/EnemySpawner.gd) owns one enemy type, its spawn radius, timing and population cap. [Enemy behavior](../script/enemy.gd) handles pursuit, attacks, hit reactions and drops. The badger starts appearing after a minute. A separate [match director](../script/MatchDirector.gd) summons the boss at three minutes of real time. Killing it opens the victory screen. For balance changes, inspect the assigned scenes and their Inspector overrides before changing script defaults.

## Shared systems and files

| Area | Responsibility |
| --- | --- |
| [AudioManager](../script/AudioManager.gd) | Scene music, menu clicks and classic combat effects. Music Survival owns its synchronized instrument playback locally. |
| [Setting](../script/Setting_volume.gd) | Reads and writes master volume in the player’s Godot user-data folder. |
| [ControlScheme](<../script/Mobile Autoload/ControlScheme.gd>) | Detects touch mode and supports desktop simulation. The two arenas implement their own control layouts. |
| [DebugTools](../script/DebugTools.gd) | Debug overlay, classic spawn and health shortcuts, and touch-mode switching. |
| [screen](../screen/) and [script](../script/) | Menu and classic scenes, reusable components and state scripts. Start at the scene that instantiates a component to see its active configuration. |
| [res](../res/), [sound track](<../sound track/>) and [magofonts](../magofonts/) | Artwork, classic audio and fonts. Godot generates imported versions under `.godot/`. Edit the source asset. |

## Verify and export

Run the **test** shortcut in the [README](../README.md) for Music Survival. It checks preview playback, beat timing during slow time, combat, queued edits, touch input, victory, defeat, retry and exit. For classic changes, enter level 1, take damage, open and resume the pause menu, and use the debug boss shortcut to check victory. **Alt+P** enables simulated mobile mode in a debug build and **Alt+O** returns to desktop.

For a browser build, install the matching Godot 4.7 export templates and use **Project → Export → Web**. The [Web preset](../export_presets.cfg) excludes unused vendor asset folders, test scripts and listening previews. If you use an asset from an excluded folder, update that filter or put the runtime asset in an included folder. Serve the exported files together over HTTP and try both entries from the main menu.
