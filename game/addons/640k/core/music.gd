extends Node
## Music. Reached from anywhere as "Music".
##
##   Music.play("cave")          plays res://music/cave.ogg (or .mp3, .wav) over and over
##   Music.play("fanfare", true) once only
##   Music.stop()
##   Music.hold(0.3)             fade to a third, Music.hold(1.0) and back

const KINDS := [".ogg", ".mp3", ".wav"]

var tune := ""
var mute := false:
	set(on):
		mute = on
		player.stream_paused = on
var player: AudioStreamPlayer
var _hold := 1.0
var _to := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, "Music")
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	add_child(player)

func play(id: String, once := false) -> void:
	if tune == id and player.playing:
		return
	stop()
	tune = id
	if id == "":
		return
	for kind in KINDS:
		var path: String = "res://music/" + id + kind
		if not ResourceLoader.exists(path):
			continue
		var s: AudioStream = load(path)
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_DISABLED if once else AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		elif "loop" in s:
			s.loop = not once
		player.stream = s
		_hold = 1.0
		_to = 1.0
		_process(0.0)
		player.play()
		player.stream_paused = mute
		return
	push_warning("640K: there is no tune called \"%s\" in res://music" % id)

func stop() -> void:
	tune = ""
	player.stop()

func hold(k: float) -> void:
	_to = k

func _process(dt: float) -> void:
	_hold = move_toward(_hold, _to, dt * 2.0)
	var v: float = Save.settings.music
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(0.0001, v * v * _hold)))
