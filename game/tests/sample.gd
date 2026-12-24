extends "res://tests/all.gd"
## Tests for the sample game, and an example of how to test a game of your own:
## a robot finds its way through the level with nothing but the player's keys.
## Run with the names of the tests:  npm test -- "sample"

const LEVEL := "res://levels/cellar.tscn"
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var lost := 0      ## gems bitten off so far
var _last_gems := 0

func here() -> Vector2i:
	return Kit.level.map.cell_at(Kit.player().global_position)

## Squares from here to there. Things that can be broken or unlocked are in the way
## but not the end of it.
func way(to: Vector2i, breaking := true) -> Array:
	var from := here()
	var came := {from: from}
	var line := [from]
	while line.size():
		var c: Vector2i = line.pop_front()
		if c == to:
			var out := [c]
			while came[c] != c:
				c = came[c]
				out.push_front(c)
			return out.slice(1)
		for s in SIDES:
			var n: Vector2i = c + s
			if came.has(n) or Kit.level.map.is_wall(n):
				continue
			var t: Node3D = Kit.level.thing_at(n)
			if n != to and Kit.level.solid(n) and not (breaking and (t is Breakable or (t is Door and not t is Gate and Save.have("key") > 0))):
				continue
			if n != to and (t is MagicPad or Kit.level.map.letter(n) == "E"):
				continue
			came[n] = c
			line.append(n)
	return []

func face(p: Vector3) -> void:
	var d: Vector3 = p - Kit.player().global_position
	Kit.player().rotation.y = atan2(-d.x, -d.z)

func danger() -> Creep:
	for c: Creep in get_tree().get_nodes_in_group("creep"):
		if c.awake and c.global_position.distance_to(Kit.player().global_position) < 3.4 and Kit.level.sees(c.cell, here()):
			return c
	return null

## Walk to a square, whipping whatever is in the way. near: stop in front of it.
func walk(to: Vector2i, near := false) -> bool:
	for i in 1500:
		if not Kit.playing():
			key(KEY_W, false)
			return false
		var now := Save.have("gem")
		lost += maxi(0, _last_gems - now)
		_last_gems = now
		var path := way(to)
		if path.is_empty():
			key(KEY_W, false)
			return here() == to
		var next: Vector3 = Kit.level.map.middle(path[0])
		var foe := danger()
		if i % 40 == 39 and OS.has_environment("TELL"): print("  at ", here(), " next ", path[0], " goal ", to, " ", Kit.level.thing_at(path[0]), " foe ", foe, " ", Kit.player().global_position)
		var block: Node3D = Kit.level.thing_at(path[0]) if Kit.level.solid(path[0]) else null
		if near and path[0] == to:
			key(KEY_W, false)
			face(next)
			await ticks(2)
			return true
		if foe:
			key(KEY_W, false)
			face(foe.global_position)
			await press(KEY_SPACE)
			await ticks(6)
		elif block is Breakable:
			key(KEY_W, false)
			face(next)
			if next.distance_to(Kit.player().global_position) > 2.6:
				key(KEY_W, true)
				await ticks(8)
				key(KEY_W, false)
			await press(KEY_SPACE)
			await ticks(24)
		elif block is Door:
			face(next)
			key(KEY_W, true)
			await ticks(20)
			key(KEY_W, false)
			await press(KEY_E)
			await ticks(70)
		else:
			face(next)
			key(KEY_W, true)
			await ticks(3)
	key(KEY_W, false)
	return false

## Pick up what lies on a square. Whatever bit the robot gets it too.
func fetch(c: Vector2i) -> bool:
	if not await walk(c):
		return false
	face(Kit.level.map.middle(c))
	key(KEY_W, true)
	await until(func(): return Kit.level.thing_at(c) == null, 40)
	key(KEY_W, false)
	return true

func find(letter: String) -> Array:
	var out := []
	for y in Kit.level.map.size.y:
		for x in Kit.level.map.size.x:
			if Kit.level.map.letter(Vector2i(x, y)) == letter:
				out.append(Vector2i(x, y))
	return out

# ---- the tests ---------------------------------------------------------------------------------
func test_shortest_way() -> void:
	await play(LEVEL)
	_last_gems = Save.have("gem")
	lost = 0
	var keys := find("K")
	check(keys.size() == 2 and find("D").size() == 2, "as many keys as doors")
	keys.sort_custom(func(a, b): return a.y > b.y)
	check(way(keys[1]).is_empty(), "the second key is out of reach at first")
	check(await fetch(keys[0]) and Save.have("key") == 1, "the first key can be had")
	check(await fetch(keys[1]) and Save.have("key") == 1, "it opens the way to the second")
	check(await walk(find("E")[0], true), "that one opens the way to the stairs")
	print("  the shortest way: %d:%02d, bitten %d times, %d gems left" % [int(Save.data.time) / 60, int(Save.data.time) % 60, lost, Save.have("gem")])
	key(KEY_W, true)
	check(await until(func(): return front() == "pages.gd"), "and the stairs are the end")
	key(KEY_W, false)

func test_everything() -> void:
	await play(LEVEL)
	_last_gems = Save.have("gem")
	lost = 0
	var level: Cellar = Kit.level
	# The lever first, for the gate; then whatever is left, nearest first.
	check(await walk(find("L")[0]), "the lever can be reached")
	await ticks(5)
	face(level.thing_at(here()).to_global(Vector3(0, 0, -1.2)))
	await ticks(3)
	check(Kit.talk.showing() == "E: PULL", "it says how to pull it: " + Kit.talk.showing())
	await press(KEY_E)
	await ticks(120)
	check(get_first("gate").is_open, "it opens the gate")
	for round_ in 120:
		var best := []
		for n in level.map.get_children():
			if (n is Pickup or (n is Breakable and (n.secret or n.may_hold_gem))) and not n.is_queued_for_deletion():
				var path := way(level.map.cell_at(n.global_position))
				if path.size() and (best.is_empty() or path.size() < best.size()):
					best = path
		if best.is_empty() or not Kit.playing():
			break
		await fetch(best[-1])
	check(await walk(find("C")[0], true), "the chest can be reached")
	face(level.thing_at(find("C")[0]).to_global(Vector3(0, 0, -0.6)))
	key(KEY_W, true)
	await ticks(25)
	key(KEY_W, false)
	check(Kit.talk.showing() == "E: OPEN", "and seen without looking down at it")
	await press(KEY_E)
	for n in level.map.get_children():
		if (n is Pickup or (n is Breakable and n.holds_gem())) and not n.is_queued_for_deletion():
			print("  still there: %s at %s, %d squares away" % [n.name, level.map.cell_at(n.global_position), way(level.map.cell_at(n.global_position)).size()])
	check(Save.data.found == level.gems, "every gem can be found: %d of %d" % [Save.data.found, level.gems])
	check(Save.data.secrets == level.secrets, "and every secret: %d of %d" % [Save.data.secrets, level.secrets])
	print("  everything: %d:%02d, bitten %d times, %d gems, %d of %d beasts" % [int(Save.data.time) / 60, int(Save.data.time) % 60, lost, Save.have("gem"), Save.data.beasts, level.beasts])

func get_first(group: String) -> Node:
	return get_tree().get_first_node_in_group(group)

func test_beasts() -> void:
	await play(LEVEL)
	var level: Cellar = Kit.level
	var p := Kit.player()
	var rat: Creep = level.map.get_node("Rat_11_2")
	await put(level.map.middle(Vector2i(7, 3)), -90)
	check(await until(func(): return rat.awake), "a rat notices the player")
	var gems := Save.have("gem")
	check(await until(func(): return Save.have("gem") < gems), "and bites, which costs a gem")
	Save.take("gem", Save.have("gem"))
	check(await until(func(): return front() == "GAME OVER", 1500), "without gems a bite is the end")
	await ticks(12)
	await press(KEY_ENTER)
	await ticks(4)
	check(await until(func(): return Kit.playing()) and Save.have("gem") == 5, "try again brings the gems back")
	level = Kit.level
	p = Kit.player()
	var cask: Creep = level.map.get_node("Cask_5_10")
	await put(level.map.middle(Vector2i(10, 9)), 0)
	await ticks(30)
	check(not cask.awake and not cask.find_child("face").visible, "a barrel with teeth keeps them shut from afar")
	await put(level.map.middle(Vector2i(8, 10)), 90)
	check(await until(func(): return cask.awake) and cask.find_child("face").visible, "until one comes near")
	for i in 40:
		if is_instance_valid(cask):
			face(cask.global_position)
			await press(KEY_SPACE)
			await ticks(20)
	check(not is_instance_valid(cask) and Save.data.beasts > 0, "three lashes finish it")
	check(p.is_on_floor(), "the player is still standing")

func test_above() -> void:
	await play(LEVEL)
	var level: Cellar = Kit.level
	await put(level.map.middle(Vector2i(2, 2)), 57)
	await press(KEY_M)
	check(level.get_node("Above").visible, "M shows the level from above")
	var from: Vector3 = Kit.player().global_position
	key(KEY_D, true)
	await ticks(20)
	key(KEY_D, false)
	var d: Vector3 = Kit.player().global_position - from
	check(d.x > 1.0 and absf(d.z) < 0.1, "right is right there: %.1v" % d)
	key(KEY_DOWN, true)
	await ticks(20)
	key(KEY_DOWN, false)
	check(Kit.player().global_position.z - from.z > 1.0, "and down is down")
	await press(KEY_M)
	check(not level.get_node("Above").visible and not Kit.player().flat, "M again goes back inside")
	Save.give("scroll")
	await put(level.map.middle(Vector2i(20, 7)), 0)
	await ticks(5)
	await press(KEY_R)
	check(Save.have("scroll") == 0 and level.map.cell_at(Kit.player().global_position) != Vector2i(20, 7), "a scroll takes the player elsewhere")
	check(Save.data.seen.has(here()), "to somewhere it has been before")
	await put(level.map.middle(Vector2i(3, 7)), 0)
	check(here() == find("T")[1], "one pad leads to the other: %s" % here())

## Somebody who mashes the keys must not be able to break anything.
func test_monkey() -> void:
	await play(LEVEL)
	Save.give("gem", 500)
	Save.give("key", 2)
	Save.give("scroll", 50)
	var all := [KEY_W, KEY_W, KEY_W, KEY_W, KEY_A, KEY_S, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_E, KEY_SPACE, KEY_SPACE, KEY_M, KEY_R, KEY_ESCAPE, KEY_ENTER, KEY_F2, KEY_UP]
	seed(int(Time.get_unix_time_from_system()))
	var been := {}
	for i in 900:
		var k: Key = all.pick_random()
		if i % 90 == 0 and Kit.playing(): # begin again in some other corner
			var c: Vector2i = find(".").pick_random()
			if not Kit.level.solid(c):
				await put(Kit.level.map.middle(c), randf() * 360.0)
		key(k, true)
		await ticks(randi_range(2, 22))
		key(k, false)
		if Kit.level == null: # found the stairs, or SAVE AND QUIT
			Kit._clear()
			await play(LEVEL)
			Save.give("gem", 500)
		var p := Kit.player() as Node3D
		if p:
			been[here()] = true
			if Kit.level.map.is_wall(here()) or p.global_position.y < -0.2 or p.global_position.y > 1.5:
				check(false, "the player got into the wall at %s, %.1v" % [here(), p.global_position])
				break
	check(been.size() > 15, "it gets around: %d squares" % been.size())
	print("  %d squares seen" % been.size())
