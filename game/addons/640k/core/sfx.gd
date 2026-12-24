extends Node
## Sound effects. Reached from anywhere as "Sfx".
##
##   Sfx.play("door")                       plays res://sounds/door.wav (or .ogg, .mp3)
##   Sfx.play("door", 0.8)                  the same, lower
##   Sfx.play("door", 1.0, global_position) comes from there, and fades with distance
##
## Some sounds come with the engine (addons/640k/sounds). One of yours with the
## same name is played instead.

const VOICES := 16
const FAR := 34.0                ## metres until a sound is gone
const PLACES := ["res://sounds/", "res://addons/640k/sounds/"]
const KINDS := [".wav", ".ogg", ".mp3"]

var mute := false
var count := 0                   ## how many have been played, for the tests
var _bank := {}
var _voices: Array[AudioStreamPlayer] = []
var _started := PackedFloat32Array()
var _last := {}                  ## when each sound last played, to stop pile-ups
var _next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in [["Sfx", 0.0], ["SfxL", -0.65], ["SfxR", 0.65]]:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, b[0])
		if b[0] == "Sfx":
			var r := AudioEffectReverb.new()
			r.room_size = 0.55
			r.damping = 0.6
			r.wet = 0.22
			r.dry = 1.0
			AudioServer.add_bus_effect(i, r)
			AudioServer.set_bus_effect_enabled(i, 0, false)
		else:
			AudioServer.set_bus_send(i, "Sfx")
			var p := AudioEffectPanner.new()
			p.pan = b[1]
			AudioServer.add_bus_effect(i, p)
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		v.bus = "Sfx"
		add_child(v)
		_voices.append(v)
	_started.resize(VOICES)
	Save.settings_changed.connect(_volume)
	_volume()

func _volume() -> void:
	var v: float = Save.settings.sound
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), linear_to_db(maxf(0.0001, v * v)))

## Makes everything ring, for caves and halls. A new level starts without it.
func echo(on: bool) -> void:
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Sfx"), 0, on)

func find(id: String) -> AudioStream:
	if not _bank.has(id):
		_bank[id] = null
		for place in PLACES:
			for kind in KINDS:
				if _bank[id] == null and ResourceLoader.exists(place + id + kind):
					_bank[id] = load(place + id + kind)
		if _bank[id] == null:
			push_warning("640K: there is no sound called \"%s\" in res://sounds" % id)
	return _bank[id]

## at is a Vector3, a Vector2 or a node that has a place.
func play(id: String, pitch := 1.0, at: Variant = null, db := 0.0) -> void:
	if id == "" or find(id) == null:
		return
	count += 1
	if mute:
		return
	var now := Time.get_ticks_msec() * 0.001
	if now - _last.get(id, -1.0) < 0.03:
		return
	var bus := "Sfx"
	if at is Node3D or at is Node2D:
		at = at.global_position
	if at is Vector3:
		var cam := Kit.stage.view.get_camera_3d()
		if cam:
			var d: Vector3 = cam.global_transform.affine_inverse() * (at as Vector3)
			var l := d.length()
			if l > FAR:
				return
			db -= 20.0 * pow(l / FAR, 1.6)
			if l > 2.0 and absf(d.x) > l * 0.45:
				bus = "SfxR" if d.x > 0 else "SfxL"
	elif at is Vector2:
		var p: Vector2 = Kit.stage.view.get_canvas_transform() * (at as Vector2) - Vector2(160, 100)
		if p.length() > 480.0:
			return
		db -= maxf(0.0, p.length() - 160.0) * 0.06
		if absf(p.x) > 60.0:
			bus = "SfxR" if p.x > 0 else "SfxL"
	_last[id] = now
	# Take a free voice, or the one that has been going longest.
	var pick := -1
	for k in VOICES:
		var i := (_next + k) % VOICES
		if not _voices[i].playing:
			pick = i
			break
	if pick < 0:
		pick = 0
		for i in VOICES:
			if _started[i] < _started[pick]:
				pick = i
	_next = (pick + 1) % VOICES
	var v := _voices[pick]
	v.stream = _bank[id]
	v.pitch_scale = clampf(pitch, 0.25, 4.0)
	v.volume_db = db
	v.bus = bus
	_started[pick] = now
	v.play()

func hush() -> void:
	for v in _voices:
		v.stop()
