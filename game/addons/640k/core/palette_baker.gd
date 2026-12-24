@tool
extends RefCounted
## Works out, for every colour there is, which two colours of a palette to mix
## and how much of each. The screen shader only has to look it up.

const N := 48        ## steps along each side of the colour cube
const NEAR := 7      ## how many of the closest colours are tried against each other

var _lab := PackedVector3Array()
var _noise := 0.3
var _sat := 1.0
var _steps := 0
var _out: Array[PackedByteArray] = []

## Red, green and blue as the eye sees them: lightness and two colour axes,
## the colour axes stretched so that hue counts for more than brightness.
static func eye(c: Color) -> Vector3:
	var q := c.srgb_to_linear()
	var l := pow(0.4122214708 * q.r + 0.5363325363 * q.g + 0.0514459929 * q.b, 1.0 / 3.0)
	var m := pow(0.2119034982 * q.r + 0.6806995451 * q.g + 0.1073969566 * q.b, 1.0 / 3.0)
	var s := pow(0.0883024619 * q.r + 0.2817188376 * q.g + 0.6299787005 * q.b, 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s,
		1.265 * (1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s),
		1.265 * (0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s))

## The table as a picture, 48*48 wide and 48 high: first colour, second colour, mix.
func bake(mode: VideoMode) -> Image:
	var colors := mode.colors()
	if colors.size() < 2:
		push_error("640K: the palette of \"%s\" needs at least two colours." % mode.name)
		return null
	_lab.clear()
	for c in colors:
		_lab.append(eye(c))
	_noise = mode.noise
	_sat = mode.saturation
	_steps = mode.patterns
	_out.resize(N)
	# Threads of its own: with the WorkerThreadPool, Godot 4.8 now and then hangs
	# when it is closed afterwards.
	var hands := clampi(OS.get_processor_count(), 1, 8)
	var threads: Array[Thread] = []
	for i in hands:
		threads.append(Thread.new())
		threads[i].start(func():
			for b in range(i, N, hands):
				_slice(b))
	for t in threads:
		t.wait_to_finish()
	var all := PackedByteArray()
	for s in _out:
		all.append_array(s)
	return Image.create_from_data(N * N, N, false, Image.FORMAT_RGB8, all)

func _slice(b: int) -> void:
	var o := PackedByteArray()
	o.resize(N * N * 3)
	var count := _lab.size()
	var few := count <= 16
	var k := count if few else NEAR
	var best := PackedInt32Array()
	var far := PackedFloat32Array()
	best.resize(k)
	far.resize(k)
	var at := 0
	for g in N:
		for r in N:
			var v := eye(Color(pow(r / float(N - 1), 1.5), pow(g / float(N - 1), 1.5), pow(b / float(N - 1), 1.5)))
			var c := Vector3(v.x, v.y * _sat, v.z * _sat)
			if few:
				for i in k:
					best[i] = i
			else:
				far.fill(1e9)
				var worst := 1e9
				for i in count:
					var d := c.distance_squared_to(_lab[i])
					if d < worst:
						var j := k - 1
						while j > 0 and far[j - 1] > d:
							far[j] = far[j - 1]
							best[j] = best[j - 1]
							j -= 1
						far[j] = d
						best[j] = i
						worst = far[k - 1]
			var lowest := 1e9
			var one := 0
			var two := 0
			var mix := 0.0
			for i in k:
				var p := _lab[best[i]]
				for j in range(i, k):
					var line := _lab[best[j]] - p
					var len := line.length_squared()
					var t := 0.0
					if len > 1e-9:
						t = clampf((c - p).dot(line) / len, 0.0, 1.0)
						if _steps > 0:
							t = roundf(t * _steps) / _steps
					# Colours far apart read as noise, not as a blend, so they cost extra.
					var e := (p + line * t).distance_squared_to(c) + _noise * len * t * (1.0 - t)
					if e < lowest:
						lowest = e
						one = best[i]
						two = best[j]
						mix = t
			if _lab[one].x > _lab[two].x: # always from dark to light, so patterns line up
				var s := one
				one = two
				two = s
				mix = 1.0 - mix
			o[at] = one
			o[at + 1] = two
			o[at + 2] = roundi(mix * 255.0)
			at += 3
	_out[b] = o

static func table_file(mode: VideoMode) -> String:
	return mode.resource_path.get_basename() + "_table.png"

## Work out one mode and save the table next to it. Returns "" or what went wrong.
static func update(mode: VideoMode) -> String:
	if mode.resource_path == "" or mode.palette == null:
		return "Save the video mode as a file and give it a palette first."
	var pic: Image = load("res://addons/640k/core/palette_baker.gd").new().bake(mode)
	if pic == null:
		return "The palette of \"%s\" needs at least two colours." % mode.name
	var file := table_file(mode)
	return "" if pic.save_png(file) == OK else "Could not write " + file
