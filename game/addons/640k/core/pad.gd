extends Node
## Controls. Reached from anywhere as "Pad".
##
## Your actions are made in Project Settings > Input Map and asked about in the
## normal Godot way, Input.is_action_pressed("jump") and so on. The buttons on a
## touch screen press those same actions, so there is nothing extra to do.
## What Pad adds:
##
##   Pad.move()          the direction being held: x is right, y is forward
##   Pad.take_look(dt)   how far to look round this tick, in radians
##   Pad.name_of("use")  what to call that button on whatever is being held
##   Pad.fill("{use}: OPEN")   the same inside a sentence
##   Pad.rumble(0.5, 0.2)      shake the gamepad or phone: how hard, how long

## The engine's own actions. They are made here so that no game can lose them.
const OWN := {
	"kit_ok": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, JOY_BUTTON_A], "kit_back": [KEY_ESCAPE, KEY_BACKSPACE, JOY_BUTTON_B],
	"kit_pause": [KEY_ESCAPE, KEY_P, JOY_BUTTON_START], "kit_video": [KEY_F2], "kit_mute": [KEY_F3],
	"kit_up": [KEY_UP, KEY_W, JOY_BUTTON_DPAD_UP], "kit_down": [KEY_DOWN, KEY_S, JOY_BUTTON_DPAD_DOWN],
	"kit_left": [KEY_LEFT, KEY_A, JOY_BUTTON_DPAD_LEFT], "kit_right": [KEY_RIGHT, KEY_D, JOY_BUTTON_DPAD_RIGHT],
}
const STICK := {"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0]}
const PADS := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "BACK", JOY_BUTTON_START: "START",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "LEFT STICK", JOY_BUTTON_RIGHT_STICK: "RIGHT STICK",
	JOY_BUTTON_DPAD_UP: "D-PAD UP", JOY_BUTTON_DPAD_DOWN: "D-PAD DOWN", JOY_BUTTON_DPAD_LEFT: "D-PAD LEFT", JOY_BUTTON_DPAD_RIGHT: "D-PAD RIGHT"}
const TURN := 2.6                ## how fast the right stick looks round, radians a second

var device := "keys"             ## keys, pad or touch: whatever was used last
var not_ok := 0                  ## until this frame ENTER means nothing: it was ALT+ENTER
var _look := Vector2.ZERO
var _info: GameInfo

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_info = GameInfo.current()
	for a in OWN:
		_add(a, OWN[a])
	for d in STICK:
		var e := InputEventJoypadMotion.new()
		e.axis = STICK[d][0]
		e.axis_value = STICK[d][1]
		e.device = -1
		InputMap.action_add_event("kit_" + d, e)
		if not InputMap.has_action(d): # a game without its own gets the usual ones
			_add(d, OWN["kit_" + d])
			InputMap.action_add_event(d, e)
	if DisplayServer.is_touchscreen_available() and OS.has_feature("mobile"):
		device = "touch"

func _add(action: String, list: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.4)
	for k in list:
		var e: InputEvent
		if k < 32: # gamepad buttons have small numbers, keys do not
			e = InputEventJoypadButton.new()
			e.button_index = k
			e.device = -1
		else:
			e = InputEventKey.new()
			e.physical_keycode = k
		InputMap.action_add_event(action, e)

func _input(e: InputEvent) -> void:
	if (e is InputEventKey and e.keycode != KEY_BACK) or (e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION): # a phone's Back is no keyboard
		device = "keys"
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		device = "pad"
	elif e is InputEventScreenTouch or e is InputEventScreenDrag:
		device = "touch"
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		add_look(e.relative * 0.0035)

## From the mouse or a finger. Counts until somebody takes it.
func add_look(by: Vector2) -> void:
	_look += by * Save.settings.look_speed

func forget_look() -> void:
	_look = Vector2.ZERO

func take_look(dt: float) -> Vector2:
	var v := _look
	_look = Vector2.ZERO
	for id in Input.get_connected_joypads():
		var s := Vector2(Input.get_joy_axis(id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y))
		if s.length() > 0.2:
			v += s * s.length() * TURN * dt * float(Save.settings.look_speed)
	return Vector2(-v.x if Save.settings.flip_x else v.x, -v.y if Save.settings.flip_y else v.y)

func move() -> Vector2:
	return Input.get_vector("left", "right", "down", "up", 0.2)

## For menus: pressed just now.
func hit(action: String) -> bool:
	if action == "kit_ok" and Engine.get_process_frames() < not_ok:
		return false
	return Input.is_action_just_pressed(action)

func name_of(action: String) -> String:
	if action == "move":
		return {"keys": "WASD OR ARROWS", "pad": "LEFT STICK", "touch": "THE STICK"}[device]
	if action == "look":
		return {"keys": "THE MOUSE", "pad": "RIGHT STICK", "touch": "DRAG A FINGER"}[device]
	if action == "pause":
		return {"keys": "ESC", "pad": "START", "touch": "THE BOLT"}[device]
	if device == "touch":
		for c in _info.controls:
			if c and c.action == action and c.label != "":
				return c.label
	if InputMap.has_action(action):
		for e in InputMap.action_get_events(action):
			if device != "pad" and e is InputEventKey:
				return OS.get_keycode_string(e.physical_keycode if e.physical_keycode else e.keycode).to_upper()
			if device == "pad" and e is InputEventJoypadButton:
				return PADS.get(e.button_index, "BUTTON %d" % e.button_index)
			if device == "pad" and e is InputEventJoypadMotion and e.axis >= JOY_AXIS_TRIGGER_LEFT:
				return "LT" if e.axis == JOY_AXIS_TRIGGER_LEFT else "RT"
		for e in InputMap.action_get_events(action):
			if device != "pad" and e is InputEventMouseButton:
				return {MOUSE_BUTTON_LEFT: "LEFT CLICK", MOUSE_BUTTON_RIGHT: "RIGHT CLICK"}.get(e.button_index, "MOUSE")
	return action.to_upper()

## Swap {use}, {jump}, {move} and so on for the button being talked about.
func fill(text: String) -> String:
	var at := text.find("{")
	while at >= 0:
		var end := text.find("}", at)
		if end < 0:
			break
		var word := name_of(text.substr(at + 1, end - at - 1))
		text = text.left(at) + word + text.substr(end + 1)
		at = text.find("{", at + word.length())
	return text

func rumble(hard: float, seconds: float) -> void:
	if not Save.settings.rumble:
		return
	if device == "pad":
		for id in Input.get_connected_joypads():
			Input.start_joy_vibration(id, hard, hard * hard, seconds)
	elif device == "touch" and OS.has_feature("mobile"):
		Input.vibrate_handheld(int(seconds * 1000.0), clampf(hard, 0.1, 1.0))
