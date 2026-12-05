class_name TimeBarUI
extends Control

@onready var time_bar: ProgressBar = $TimeBar
@onready var time_label: Label = $TimeLabel

@export var player_path: NodePath
var _countdown_health: CountdownHealth
var _shown_time := -1
var _shown_max := -1

func _ready() -> void:
	_bind_to_player()

func _process(_delta: float) -> void:
	_bind_to_player()

func _bind_to_player() -> void:
	var player := get_node_or_null(player_path)
	if not player:
		return
	_countdown_health = player.get_node_or_null("CountdownHealth") as CountdownHealth
	if not _countdown_health or not _countdown_health.is_node_ready():
		return
	_countdown_health.health_changed.connect(_on_health_changed)
	_countdown_health.tree_exiting.connect(_unbind_player, CONNECT_ONE_SHOT)
	set_process(false)
	_on_health_changed(_countdown_health.current, _countdown_health.max_time)

func _unbind_player() -> void:
	_countdown_health.health_changed.disconnect(_on_health_changed)
	_countdown_health = null
	set_process(true)

func _on_health_changed(current: float, maximum: float) -> void:
	time_bar.max_value = maximum
	time_bar.value = current
	var seconds := ceili(current)
	var max_seconds := ceili(maximum)
	if seconds != _shown_time or max_seconds != _shown_max:
		_shown_time = seconds
		_shown_max = max_seconds
		time_label.text = "%02d / %02d" % [seconds, max_seconds]
