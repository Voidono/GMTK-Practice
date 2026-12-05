extends Sprite2D

const SKIN := preload("res://res/Slime/idle/Slime1.png")
var shove := Vector2.ZERO
var age := 0.0
var speed := 65.0
var hits := 0

func _ready() -> void:
	texture = SKIN
	scale = Vector2.ONE * 0.84
	add_to_group("loop_slimes")

func advance(delta: float, target: Vector2) -> void:
	age += delta
	var direction := position.direction_to(target)
	position += (direction * speed + shove) * delta
	shove = shove.move_toward(Vector2.ZERO, 1400 * delta)
	position = position.clamp(Vector2(12, 12), Vector2(636, 528))
	flip_h = direction.x < 0
	offset.y = -absf(sin(age * 5)) * 3
