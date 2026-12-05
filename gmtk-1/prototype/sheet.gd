extends Control

signal cell_pressed(row: int, col: int)
const BG := Color("#121921")
const PANEL := Color("#202f3b")
const MUTED := Color("#a8bdc5")
const WHITE := Color("#f1f2e8")
const MINT := Color("#72efce")
const GOLD := Color("#ffc36e")
const PITCH := ["C", "D", "E", "G"]

var title: Label
var phase_title: Label
var status: Label
var hint: Label
var timing: Label
var primary: Button
var secondary: Button
var dash: Button
var touches := {}
var menu: Button
var cells: Array[Button] = []
var columns: Array[Label] = []
var rows: Array[Label] = []
var head := ColorRect.new()
var _next_timer_update := 0

func label_at(caption: String, x: int, y: int, font_size: int, ink: Color) -> Label:
	var item := Label.new()
	item.position = Vector2(x, y)
	item.text = caption
	item.add_theme_font_override("font", ThemeDB.fallback_font)
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", ink)
	add_child(item)
	return item

func box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style

func button_at(caption: String, x: int, y: int, w: int, h: int) -> Button:
	var b := Button.new()
	b.position = Vector2(x, y)
	b.size = Vector2(w, h)
	b.text = caption
	b.set_meta("click_sound_connected", true)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("normal", box(PANEL, Color("#465963")))
	b.add_theme_stylebox_override("hover", box(Color("#354b56"), WHITE))
	add_child(b)
	return b

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = size
	add_child(bg)
	label_at("MUSIC SURVIVAL", 18, 14, 12, MINT)
	title = label_at("Downbeat", 16, 30, 35, WHITE)
	phase_title = label_at("", 18, 90, 20, WHITE)
	status = label_at("", 18, 124, 14, MUTED)
	for col in 4:
		columns.append(label_at("%d" % (col + 1), 0, 0, 14, MUTED))
	for row in 2:
		rows.append(label_at(["Piano", "Bass"][row], 18, 0, 16, [MINT, GOLD][row]))
		for col in 4:
			var b := button_at("", 0, 0, 42, 36)
			b.pressed.connect(func(): cell_pressed.emit(row, col))
			cells.append(b)
	add_child(head)
	head.color = WHITE
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint = label_at("", 18, 302, 15, WHITE)
	hint.size.x = 279
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timing = label_at("", 18, 378, 14, GOLD)
	secondary = button_at("Preview loop", 18, 405, 276, 32)
	primary = button_at("", 18, 444, 276, 44)
	primary.add_theme_stylebox_override("normal", box(Color("#24534f"), MINT))
	menu = button_at("Main menu", 18, 500, 112, 27)
	dash = button_at("Dash", 18, 392, 276, 48)
	dash.pressed.connect(func(): get_parent().arena.dash_requested = true)

# Route each finger independently so holding the stick leaves the sheet tappable.
func _input(event: InputEvent) -> void:
	if not ControlScheme.is_touch:
		touches.clear()
		return
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
	if not event is InputEventScreenTouch:
		return
	if event.pressed:
		for control in get_children():
			if control is Button and control.visible and not control.disabled and control.mouse_filter != Control.MOUSE_FILTER_IGNORE and control.get_global_rect().has_point(event.position):
				touches[event.index] = control
				get_viewport().set_input_as_handled()
				return
	elif touches.has(event.index):
		var button: Button = touches[event.index]
		touches.erase(event.index)
		get_viewport().set_input_as_handled()
		if not event.canceled and button.visible and not button.disabled and button.get_global_rect().has_point(event.position):
			button.pressed.emit()

func display(game) -> void:
	var compose: bool = game.phase == game.Phase.COMPOSE
	var wave: bool = game.phase == game.Phase.WAVE
	var large: bool = compose or game.editing
	var finished := not compose and not wave
	var touch := ControlScheme.is_touch
	dash.visible = touch and wave
	secondary.position.y = 390 if touch else 405
	secondary.size.y = 48 if touch else 32
	menu.size.y = 44 if touch else 27
	menu.position.y = 494 if touch else 500
	timing.position.y = 360 if touch else 378
	phase_title.text = "Compose  /  Wave %d" % (game.wave + 1) if compose else "Quick edit" if game.editing else "Wave %d  /  3" % (game.wave + 1)
	if finished:
		phase_title.text = "Victory" if game.hp > 0 else "Defeated"
	update_status(game)
	var step := 55 if large else 43
	var h := 50 if large and touch else 43 if large else 28
	for col in 4:
		columns[col].position = Vector2(82 + col * step, 166)
	for row in 2:
		var ink: Color = [MINT, GOLD][row]
		rows[row].position.y = 197 + row * (h + 6)
		for col in 4:
			var b := cells[row * 4 + col]
			var active: bool = game.occupied(row, col)
			var queued: bool = game.pending.x == row and game.pending.z == col
			var chosen: bool = game.selected == Vector2i(row, col)
			b.position = Vector2(72 + col * step, 190 + row * (h + 6))
			b.size = Vector2(step - 5, h)
			b.text = PITCH[game.pitch_index(row, col)] if active else "+" if queued else "·"
			b.tooltip_text = "%s on beat %d" % [rows[row].text, col + 1]
			b.mouse_filter = Control.MOUSE_FILTER_STOP if large else Control.MOUSE_FILTER_IGNORE
			var style := b.get_theme_stylebox("normal") as StyleBoxFlat
			style.bg_color = ink.darkened(0.52) if active else PANEL
			style.border_color = WHITE if chosen else ink if active or queued else Color("#40525d")
			b.modulate = WHITE if not chosen else Color("#fff8bd")
	update_beat(game.beat, game.playing)
	if finished:
		hint.text = "All three waves survived." if game.hp > 0 else "Out of hits. Retry with a fresh bar."
	elif large:
		if game.selected.x >= 0:
			hint.text = "Choose an empty beat in the %s row." % rows[game.selected.x].text
		else:
			hint.text = "Select a note, then an empty beat in its row. Try moving Bass from 3 to 4."
	else:
		hint.text = "Piano shoots. Bass pushes nearby slimes. Stack both for a knockback shot."
	if compose:
		timing.text = "Drag stick to move   /   Tap to dash" if touch else "WASD move   /   Space dash   /   RMB edit"
	elif finished:
		timing.text = ""
	primary.text = "Play Wave" if compose else "Cancel edit" if game.editing else "Quick edit  /  RMB" if wave else "Retry"
	if touch and wave and not game.editing:
		primary.text = "Quick edit"
	secondary.visible = compose
	secondary.text = "Stop preview" if game.playing else "Preview loop"
	_next_timer_update = 0
	update_timers(game, Time.get_ticks_usec())

func update_status(game) -> void:
	var caption := "%d BPM    /    %d hits left" % [game.tempo, game.hp]
	if game.phase == game.Phase.WAVE:
		caption += "    /    Bar %d of %d" % [game.bar, game.wave_bars[game.wave]]
	status.text = caption

func update_beat(beat: int, playing: bool) -> void:
	for col in columns.size():
		columns[col].modulate = WHITE if col == beat else MUTED
	head.visible = playing
	if playing and beat >= 0:
		head.position = cells[beat].position - Vector2(0, 5)
		head.size = Vector2(cells[beat].size.x, 3)

func update_timers(game, now: int) -> void:
	if now < _next_timer_update:
		return
	if game.phase != game.Phase.WAVE:
		primary.disabled = false
		return
	var wait := maxf(0, (game.ready_at - now) / 1000000.0)
	primary.disabled = not game.editing and (wait > 0 or game.pending.x >= 0)
	# The countdown shows tenths. Still wake on the exact cooldown boundary.
	_next_timer_update = mini(now + 50000, game.ready_at) if wait > 0 else now + 50000
	if game.editing:
		var remaining := maxf(0, (game.edit_until - now) / 1000000.0)
		timing.text = "Edit   %.1fs" % remaining if ControlScheme.is_touch else "Edit   %.1fs     /     Esc to cancel" % remaining
	elif game.pending.x >= 0:
		timing.text = "%s → %d next bar   /   %.1fs cooldown" % [rows[game.pending.x].text, game.pending.z + 1, wait]
	elif wait > 0:
		timing.text = "Quick edit ready in %.1fs" % wait
	else:
		timing.text = "Drag stick to move   /   Tap to dash" if ControlScheme.is_touch else "WASD move   /   Space dash"
