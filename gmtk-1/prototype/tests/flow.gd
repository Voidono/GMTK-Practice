extends SceneTree

# Run with godot --headless --path . --script res://prototype/tests/flow.gd
var failures := 0
var events: Array = []
var pulse_ids: Array = []

func _initialize() -> void:
	run.call_deferred()

func check(result: bool, message: String) -> void:
	if result:
		print("PASS ", message)
	else:
		failures += 1
		printerr("FAIL ", message)

func click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = point
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e, true)
	await process_frame

func right_click() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = Vector2(700, 200)
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = down
		root.push_input(e, true)
	await process_frame

func finger(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)

func tap(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	finger(1, point, true)
	finger(1, point, false)

func on_beat(col: int, piano: bool, bass: bool, g) -> void:
	events.append([g.bar, col, Time.get_ticks_msec(), piano, bass])
	for ring in g.arena.rings:
		if ring.age == 0:
			pulse_ids.append([g.bar, col])

func run() -> void:
	change_scene_to_file("res://screen/menu.tscn")
	await scene_changed
	await click(current_scene.get_node("MusicSurvival"))
	await process_frame
	var g = current_scene
	check(g != null and g.name == "Downbeat", "main menu opens composition")
	if failures:
		quit(1)
		return
	var ui = g.sheet
	check(g.notes == [5, 4] and not g.playing, "starting budget and silent safe phase")
	await click(ui.secondary)
	await create_timer(2.08).timeout
	check(g.bar == 2 and g.instruments.voices[0].playing and g.arena.foes.is_empty(), "preview repeats with targetless piano playback")
	check(not g.instruments.backing.playing, "composition preview isolates the player arrangement")
	await click(ui.cells[6])
	await click(ui.cells[7])
	check(g.notes == [5, 8], "sheet moves bass during preview")
	await click(ui.cells[7])
	await click(ui.cells[6])
	await click(ui.secondary)
	check(not g.playing, "preview stop")
	g.beat_played.connect(on_beat.bind(g))
	# Shorten later waves for this transition test.
	g.wave_bars = Vector3i(5, 1, 1)
	g.wave_enemy_speed = Vector3(12, 12, 12)
	g.edit_cooldown = 1
	await click(ui.primary)
	check(g.phase == g.Phase.WAVE and g.arena.shots.size() == 1, "play starts on beat one with a targeted shot")
	check(g.instruments.backing.playing and not g.instruments.kick.playing, "combat starts the backing without doubling drums")
	var origin: Vector2 = g.arena.hero
	Input.action_press("left")
	await create_timer(0.12).timeout
	check(g.arena.hero.x > origin.x + 10, "D movement")
	Input.action_press("dash")
	await physics_frame
	await physics_frame
	Input.action_release("dash")
	check(g.arena.dash_left > 0, "dash starts during automatic playback")
	await right_click()
	check(g.editing and is_equal_approx(Engine.time_scale, g.edit_slow_scale), "right click opens quick edit")
	origin = g.arena.hero
	await create_timer(1.06, true, false, true).timeout
	Input.action_release("left")
	check(g.arena.hero.x > origin.x + 100, "movement remains responsive in slow time")
	check(events.size() >= 3 and events[2][3] and events[2][4], "stacked beat plays both parts")
	check(g.arena.shots.any(func(s): return s.accent), "stacked shot carries knockback")
	await click(ui.cells[6])
	await click(ui.cells[1])
	check(g.editing and g.pending.x < 0, "wrong-row destination rejected")
	await click(ui.cells[7])
	check(not g.editing and g.pending == Vector3i(1, 2, 3) and g.notes == [5, 4] and Engine.time_scale == 1, "one edit closes, restores speed and queues bass")
	await right_click()
	check(not g.editing, "cooldown blocks immediate re-entry")
	await create_timer(2.5).timeout
	check(g.notes == [5, 8] and g.pending.x < 0, "new bar commits queued position")
	check(pulse_ids == [[1, 2], [2, 3]], "one actual pulse per bar, beat three then beat four")
	var stable := true
	for i in range(1, events.size()):
		var dt: int = events[i][2] - events[i - 1][2]
		stable = stable and absi(dt - 500) < 60
	check(stable, "120 BPM across slow activation and release")
	await right_click()
	await click(ui.cells[7])
	await right_click()
	check(not g.editing and Engine.time_scale == 1 and g.pending.x < 0 and g.notes == [5, 8], "cancel discards selection")
	await create_timer(6.5).timeout
	check(g.phase == g.Phase.COMPOSE and g.wave == 1 and g.notes == [5, 8] and not g.playing, "intermission preserves arrangement")
	check(not g.instruments.backing.playing and g.completed_wave_bars == 5, "intermission stops music and remembers five bars")
	for i in 2:
		await click(ui.primary)
		check(absf(g.instruments.backing.get_playback_position() - g.completed_wave_bars * 2.0) < 0.25, "next wave resumes on the expected downbeat")
		await create_timer(2.14).timeout
	check(g.phase == g.Phase.WON and not g.playing, "win after third wave")
	var old: WeakRef = weakref(g)
	await click(ui.primary)
	await process_frame
	g = current_scene
	check(old.get_ref() == null and g.hp == 3 and g.notes == [5, 4] and not g.playing, "win retry resets scene and loop")
	await click(g.sheet.primary)
	# Exercise real contact damage, bypassing only the enemies' travel time.
	for i in 3:
		if g.arena.foes.is_empty():
			g.arena.spawn()
		g.arena.foes[0].position = g.arena.hero + Vector2(4, 0)
		await physics_frame
		await physics_frame
		await create_timer(1.2).timeout
	check(g.phase == g.Phase.LOST and not g.playing, "three contact hits end encounter")
	await click(g.sheet.primary)
	await process_frame
	g = current_scene
	check(g.hp == 3 and g.wave == 0 and g.phase == g.Phase.COMPOSE, "loss retry resets encounter")
	root.get_node("ControlScheme").debug_set_touch_mode(true)
	tap(g.sheet.primary)
	var stick_point: Vector2 = g.arena.to_global(g.arena.STICK + Vector2(45, 0))
	finger(0, stick_point, true)
	tap(g.sheet.dash)
	await physics_frame
	await physics_frame
	check(g.arena.dash_left > 0 and g.arena.stick.x > 0.6, "second finger dashes while stick is held")
	tap(g.sheet.primary)
	tap(g.sheet.cells[6])
	tap(g.sheet.cells[7])
	check(g.pending == Vector3i(1, 2, 3) and not g.editing and g.arena.finger == 0, "touch edit queues a note while moving")
	finger(0, stick_point, false)
	check(g.arena.stick == Vector2.ZERO, "lifting movement finger recenters stick")
	root.get_node("ControlScheme").debug_set_touch_mode(false)
	await click(g.sheet.menu)
	await process_frame
	await click(current_scene.get_node("MusicSurvival"))
	await process_frame
	g = current_scene
	await click(g.sheet.primary)
	await right_click()
	old = weakref(g)
	await click(g.sheet.menu)
	await process_frame
	check(current_scene.name == "Menu" and Engine.time_scale == 1 and old.get_ref() == null, "exit during slow edit restores time and frees transport")
	# Let the autoload and audio mixer retire the resumed menu track before
	# shutting down the headless process.
	unload_current_scene()
	await create_timer(0.5).timeout
	print("Failures: ", failures)
	quit(1 if failures else 0)
