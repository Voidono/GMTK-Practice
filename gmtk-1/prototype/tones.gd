extends Node

const NOTES := [
	preload("res://prototype_music/samples/piano-C4.wav"),
	preload("res://prototype_music/samples/piano-D4.wav"),
	preload("res://prototype_music/samples/piano-E4.wav"),
	preload("res://prototype_music/samples/piano-G4.wav"),
	preload("res://prototype_music/samples/bass-C2.wav"),
	preload("res://prototype_music/samples/bass-D2.wav"),
	preload("res://prototype_music/samples/bass-E2.wav"),
	preload("res://prototype_music/samples/bass-G2.wav"),
]
const KICK := preload("res://prototype_music/samples/kick.wav")
const HAT := preload("res://prototype_music/samples/hat.wav")
const BACKING := preload("res://prototype_music/backing/upbeat-arena-10min.ogg")
const MIX_GAIN := 0.5

var voices: Array[AudioStreamPlayer] = []
var kick: AudioStreamPlayer
var hat: AudioStreamPlayer
var backing: AudioStreamPlayer

func _ready() -> void:
	for sound in NOTES:
		voices.append(make_voice(sound))
	kick = make_voice(KICK, 0.34)
	hat = make_voice(HAT, 0.22)
	backing = make_voice(BACKING, 0.65)

func start_backing(completed_bars: int, tempo: int) -> void:
	# The recording is in concert pitch at its authored tempo.
	if tempo == roundi(BACKING.bpm):
		var seconds_per_bar := 60.0 * BACKING.bar_beats / BACKING.bpm
		backing.play(fmod(completed_bars * seconds_per_bar, BACKING.get_length()))

func make_voice(sound: AudioStream, level: float = 1.0) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = sound
	voice.volume_linear = level * MIX_GAIN
	add_child(voice)
	return voice

func strike(row: int, pitch_index: int) -> void:
	voices[row * 4 + pitch_index].play()

func percussion(beat: int) -> void:
	if backing.playing:
		return
	if beat == 0:
		kick.play()
	elif beat % 2 == 1:
		hat.play()

func silence() -> void:
	for voice in voices:
		voice.stop()
	kick.stop()
	hat.stop()
	backing.stop()
