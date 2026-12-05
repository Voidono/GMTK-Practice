extends Node2D

signal beat_played(column: int, piano: bool, bass: bool)

@export_group("Transport")
@export_range(60, 180, 1) var tempo := 120
@export_group("Waves", "wave_")
@export var wave_bars := Vector3i(7, 9, 11)
@export var wave_spawn_interval := Vector3(1.2, 0.85, 0.58)
@export var wave_enemy_speed := Vector3(68, 83, 98)
@export_group("Quick edit", "edit_")
@export_range(0.05, 0.8, 0.05) var edit_slow_scale := 0.22
@export_range(1, 12, 0.5) var edit_window := 4.5
@export_range(1, 16, 0.5) var edit_cooldown := 5.0

enum Phase { COMPOSE, WAVE, WON, LOST }
var phase := Phase.COMPOSE
var wave := 0
var completed_wave_bars := 0
var hp := 3
# One four-bit mask per instrument, least significant bit is beat one.
var notes := [5, 4]
var pending := Vector3i(-1, -1, -1) # row, source, destination
var selected := Vector2i(-1, -1)
var editing := false
var edit_until := 0
var ready_at := 0
var playing := false
var beat := -1
var bar := 0
var next_tick := 0
@onready var sheet := $Sheet
@onready var arena := $Arena
@onready var instruments := $Instruments

func _ready() -> void:
	set_process(false)
	get_viewport().size_changed.connect(center_stage)
	ControlScheme.mode_changed.connect(_on_scheme_changed)
	center_stage()
	arena.hit.connect(take_hit)
	sheet.cell_pressed.connect(cell)
	sheet.primary.pressed.connect(primary_action)
	sheet.secondary.pressed.connect(secondary_action)
	sheet.menu.pressed.connect(leave)
	refresh()

func center_stage() -> void:
	var viewport_size := get_viewport_rect().size
	var touch := ControlScheme.is_touch
	var stacked := touch and viewport_size.y > viewport_size.x
	var extent := Vector2(648, 1080) if stacked else Vector2(960, 540)
	scale = Vector2.ONE * (minf(viewport_size.x / extent.x, viewport_size.y / extent.y) if touch else 1.0)
	position = ((viewport_size - extent * scale) / 2).floor()
	arena.position = Vector2.ZERO if touch else Vector2(312, 0)
	sheet.position = Vector2(168, 540) if stacked else Vector2(648, 0) if touch else Vector2.ZERO

func _on_scheme_changed(_touch: bool) -> void:
	arena.reset_touch()
	center_stage()
	refresh()

func start_clock() -> void:
	bar = 0
	beat = -1
	playing = true
	set_process(true)
	next_tick = Time.get_ticks_usec()
	advance_clock(next_tick)

func stop_clock() -> void:
	playing = false
	set_process(false)
	beat = -1
	instruments.silence()

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if editing and now >= edit_until:
		close_edit()
	if playing:
		advance_clock(now)
	if phase == Phase.WAVE:
		sheet.update_timers(self, now)

func advance_clock(now: int) -> void:
	while playing and now >= next_tick:
		next_tick += roundi(60000000.0 / tempo)
		beat = (beat + 1) % 4
		if beat == 0:
			bar += 1
			if pending.x >= 0:
				apply_pending()
				refresh()
			elif phase == Phase.WAVE:
				sheet.update_status(self)
			if phase == Phase.WAVE and bar > maxi(1, wave_bars[wave]):
				end_wave()
				return
		var piano := occupied(0, beat)
		var bass := occupied(1, beat)
		instruments.percussion(beat)
		if piano:
			instruments.strike(0, beat)
			if phase == Phase.WAVE:
				arena.fire(bass)
		if bass:
			instruments.strike(1, pitch_index(1, beat))
			if phase == Phase.WAVE:
				arena.pulse()
		beat_played.emit(beat, piano, bass)
		sheet.update_beat(beat, playing)

func occupied(row: int, col: int) -> bool:
	return bool(notes[row] & (1 << col))

func pitch_index(row: int, col: int) -> int:
	# A solo bass resolves to C. A stacked bass doubles the piano two octaves down.
	return col if row == 0 or occupied(0, col) else 0

func cell(row: int, col: int) -> void:
	if phase != Phase.COMPOSE and not editing:
		return
	if occupied(row, col):
		selected = Vector2i(row, col)
	elif selected.x == row:
		pending = Vector3i(row, selected.y, col)
		selected = Vector2i(-1, -1)
		if editing:
			close_edit()
		else:
			apply_pending()
	refresh()

func apply_pending() -> void:
	if pending.x >= 0:
		notes[pending.x] = (notes[pending.x] & ~(1 << pending.y)) | (1 << pending.z)
		pending = Vector3i(-1, -1, -1)

func primary_action() -> void:
	match phase:
		Phase.COMPOSE:
			stop_clock()
			selected = Vector2i(-1, -1)
			phase = Phase.WAVE
			ready_at = 0
			arena.begin(maxf(0.1, wave_spawn_interval[wave]), maxf(1, wave_enemy_speed[wave]))
			instruments.start_backing(completed_wave_bars, tempo)
			start_clock()
		Phase.WAVE:
			toggle_edit()
		_:
			get_tree().reload_current_scene()
	refresh()

func secondary_action() -> void:
	if phase == Phase.COMPOSE:
		if playing:
			stop_clock()
		else:
			start_clock()
	refresh()

func _input(event: InputEvent) -> void:
	if phase != Phase.WAVE:
		return
	if event.is_action_pressed("time_slow") or (editing and event.is_action_pressed("ui_cancel")):
		toggle_edit()
		get_viewport().set_input_as_handled()

func toggle_edit() -> void:
	var now := Time.get_ticks_usec()
	if editing:
		close_edit()
	elif now >= ready_at and pending.x < 0:
		editing = true
		edit_until = now + roundi(edit_window * 1000000)
		Engine.time_scale = edit_slow_scale
	refresh()

func close_edit() -> void:
	editing = false
	selected = Vector2i(-1, -1)
	Engine.time_scale = 1
	ready_at = Time.get_ticks_usec() + roundi(edit_cooldown * 1000000)
	refresh()

func end_wave() -> void:
	completed_wave_bars += bar - 1
	stop_clock()
	arena.clear()
	close_edit()
	wave += 1
	phase = Phase.WON if wave == 3 else Phase.COMPOSE
	refresh()

func take_hit() -> void:
	hp -= 1
	sheet.update_status(self)
	if hp <= 0:
		stop_clock()
		arena.clear()
		close_edit()
		pending = Vector3i(-1, -1, -1)
		phase = Phase.LOST
	refresh()

func refresh() -> void:
	sheet.display(self)

func leave() -> void:
	stop_clock()
	Engine.time_scale = 1
	get_tree().change_scene_to_file("res://screen/menu.tscn")

func _exit_tree() -> void:
	Engine.time_scale = 1
	playing = false
