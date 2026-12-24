class_name Breakable
extends StaticBody3D
## Something the whip can knock to pieces: a barrel, a cobweb, a rotten wall.
## It stays broken when the game is saved.

@export var sound := "smash"
@export var dust := Color(0.5, 0.3, 0.15)
@export var pieces := 14
## From its middle to where the whip meets it, in metres.
@export var thick := 0.3
## A wall nobody knew was hollow. The game counts these.
@export var secret := false
## Some of them, always the same ones, have a gem inside.
@export var may_hold_gem := false

func _enter_tree() -> void:
	add_to_group("whip")
	add_to_group("solid")

func _ready() -> void:
	if Save.marked(self):
		queue_free()

func holds_gem() -> bool:
	return may_hold_gem and hash(str(name)) % 3 > 0

func whipped(_who: Node3D) -> void:
	Save.mark(self)
	Sfx.play(sound, randf_range(0.9, 1.1), self)
	Kit.level.puff(global_position + Vector3.UP, dust, pieces)
	if secret:
		Save.data.secrets += 1
		Sfx.play("secret")
		Kit.say("THE WALL WAS HOLLOW!")
	if holds_gem():
		Kit.level.drop_gem(global_position)
	queue_free()
