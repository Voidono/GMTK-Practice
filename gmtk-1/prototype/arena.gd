extends Node2D

signal hit
const Slime := preload("res://prototype/slime.gd")
const Finder := preload("res://script/Targeting.gd")
const HERO := preload("res://res/image/Untitled_7-d3e4.png")
const FIELD := Vector2(648, 540)
const MINT := Color("#72efce")
const GOLD := Color("#ffc36e")
const PULSE_RANGE := 102.0

class Shot:
	var pos: Vector2
	var velocity: Vector2
	var accent: bool

class Ring:
	var pos: Vector2
	var age := 0.0

var hero := Vector2(324, 270)
var facing := Vector2.RIGHT
var finder := Finder.new()
var foes: Array[Slime] = []
var shots: Array[Shot] = []
var rings: Array[Ring] = []
var running := false
var speed := 65.0
var interval := 1.05
var spawn_left := 0.0
var dash_left := 0.0
var dash_charge := 0.0
var dash_dir := Vector2.RIGHT
var immunity := 0.0
var steps := 0.0
var moving := false
var spawn_count := 0
const STICK := Vector2(89, 450)
const RADIUS := 61.0
var finger := -1
var stick := Vector2.ZERO
var dash_requested := false

func reset_touch() -> void:
	finger = -1
	stick = Vector2.ZERO
	dash_requested = false
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset_touch()

func _input(event: InputEvent) -> void:
	if not running or not ControlScheme.is_touch:
		return
	if event is InputEventScreenTouch:
		var offset := to_local(event.position) - STICK
		if event.pressed and finger == -1 and offset.length() <= RADIUS + 12:
			finger = event.index
			stick = (offset / RADIUS).limit_length()
		elif not event.pressed and finger == event.index:
			finger = -1
			stick = Vector2.ZERO
		else:
			return
	elif event is InputEventScreenDrag and event.index == finger:
		stick = ((to_local(event.position) - STICK) / RADIUS).limit_length()
	else:
		return
	get_viewport().set_input_as_handled()

func _ready() -> void:
	# Repeat one tiny floor tile. Canvas keeps it while the actors redraw.
	var tile := Image.create_empty(24, 24, false, Image.FORMAT_RGB8)
	tile.fill(Color("#101f29"))
	tile.fill_rect(Rect2i(0, 0, 2, 2), Color("#29404c"))
	var floor_sprite := Sprite2D.new()
	floor_sprite.texture = ImageTexture.create_from_image(tile)
	floor_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	floor_sprite.region_enabled = true
	floor_sprite.region_rect = Rect2(Vector2.ZERO, FIELD)
	floor_sprite.centered = false
	floor_sprite.show_behind_parent = true
	add_child(floor_sprite)
	finder.target_group = &"loop_slimes"
	add_child(finder)
	finder.set_physics_process(false)
	set_physics_process(false)

func begin(spawn_interval: float, enemy_speed: float) -> void:
	clear()
	hero = FIELD / 2
	speed = enemy_speed
	interval = spawn_interval
	running = true
	set_physics_process(true)
	spawn()
	spawn_left = interval

func clear() -> void:
	reset_touch()
	running = false
	set_physics_process(false)
	for foe in foes:
		foe.free()
	foes.clear()
	shots.clear()
	rings.clear()
	dash_left = 0
	dash_charge = 0
	immunity = 0
	moving = false
	queue_redraw()

func spawn() -> void:
	var foe := Slime.new()
	# Rotate entry sides so a stationary player cannot cover one doorway.
	var edge := spawn_count % 4
	var along := randf_range(0.13, 0.87)
	foe.position = [Vector2(16, along * FIELD.y), Vector2(along * FIELD.x, 16),
		Vector2(FIELD.x - 16, along * FIELD.y), Vector2(along * FIELD.x, FIELD.y - 16)][edge]
	spawn_count += 1
	foe.speed = speed
	add_child(foe)
	foes.append(foe)

func fire(accent: bool) -> void:
	finder.position = hero
	var target := finder._find_nearest()
	if target:
		var shot := Shot.new()
		shot.pos = hero
		shot.velocity = hero.direction_to(to_local(target.global_position)) * 480
		shot.accent = accent
		shots.append(shot)

func pulse() -> void:
	var ring := Ring.new()
	ring.pos = hero
	rings.append(ring)
	for foe in foes:
		if hero.distance_squared_to(foe.position) <= PULSE_RANGE * PULSE_RANGE:
			foe.shove = hero.direction_to(foe.position) * 490

func _physics_process(delta: float) -> void:
	if not running:
		return
	var real_delta := delta / Engine.time_scale
	var move := Input.get_vector("right", "left", "up", "down")
	if stick.length() > 0.12:
		move = stick
	moving = move != Vector2.ZERO
	if moving:
		facing = move
		steps += real_delta
	dash_charge = maxf(0, dash_charge - real_delta)
	if (dash_requested or Input.is_action_just_pressed("dash")) and dash_charge <= 0:
		dash_dir = facing
		dash_left = 0.16
		dash_charge = 0.95
	dash_requested = false
	if dash_left > 0:
		hero += dash_dir * 480 * real_delta
		dash_left -= real_delta
	else:
		hero += move * 165 * real_delta
	hero = hero.clamp(Vector2(16, 18), FIELD - Vector2(16, 18))
	immunity = maxf(0, immunity - delta)
	spawn_left -= delta
	if spawn_left <= 0:
		spawn()
		spawn_left += interval
	for foe in foes:
		foe.advance(delta, hero)
		if immunity <= 0 and dash_left <= 0 and hero.distance_squared_to(foe.position) < 19 * 19:
			immunity = 1.15
			foe.shove = hero.direction_to(foe.position) * 400
			hit.emit()
			if not running:
				return
	# Resolve shots oldest first even when a hit removes one mid-tick.
	var i := 0
	while i < shots.size():
		var shot := shots[i]
		shot.pos += shot.velocity * delta
		if not Rect2(Vector2.ZERO, FIELD).has_point(shot.pos):
			shots.remove_at(i)
			continue
		var collided := false
		for foe in foes:
			if shot.pos.distance_squared_to(foe.position) <= 18 * 18:
				if shot.accent:
					foe.shove = shot.velocity.normalized() * 520
				foe.hits += 1
				if foe.hits >= 2:
					foes.erase(foe)
					foe.free()
				collided = true
				break
		if collided:
			shots.remove_at(i)
		else:
			i += 1
	for index in range(rings.size() - 1, -1, -1):
		var ring := rings[index]
		ring.age += delta
		if ring.age >= 0.27:
			rings.remove_at(index)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2(6, 6), FIELD - Vector2(12, 12)), Color("#42606a"), false, 2)
	for ring in rings:
		var progress := ring.age / 0.27
		draw_arc(ring.pos, maxf(2, PULSE_RANGE * progress), 0, TAU, 64, Color(GOLD, 1 - progress), 4, true)
	for shot in shots:
		var p := shot.pos
		var ink := GOLD if shot.accent else MINT
		draw_line(p - shot.velocity.normalized() * 18, p, Color(ink, 0.4), 2)
		draw_circle(p, 4, ink)
		draw_polyline(PackedVector2Array([p + Vector2(3, 0), p + Vector2(3, -12), p + Vector2(9, -9)]), ink, 3)
	var ink := Color("#ff8282") if immunity > 0 else MINT
	draw_arc(hero, 15, 0, TAU, 32, ink, 2, true)
	if dash_left > 0:
		draw_line(hero - dash_dir * 29, hero, MINT, 6)
	var frame := int(steps * 8) % 3 if moving else 0
	var first := 0
	if absf(facing.x) > absf(facing.y):
		first = 6 if facing.x < 0 else 9
	elif facing.y < 0:
		first = 3
	var tile := Vector2((first + frame) % 8, floori((first + frame) / 8.0))
	draw_texture_rect_region(HERO, Rect2(hero - Vector2(22, 26), Vector2(44, 44)), Rect2(tile * 32, Vector2(32, 32)))
	if running and ControlScheme.is_touch:
		draw_circle(STICK, RADIUS, Color(0.08, 0.17, 0.20, 0.65))
		draw_arc(STICK, RADIUS, 0, TAU, 48, Color(MINT, 0.65), 2, true)
		draw_circle(STICK + stick * 36, 24, Color(MINT, 0.55))
