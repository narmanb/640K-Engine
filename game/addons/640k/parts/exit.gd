class_name Exit
extends Area3D
## Walk into it to leave the level. Give the node a CollisionShape3D.

## The scene to go to. Leave empty if this is the end of the game.
@export_file("*.tscn", "*.scn") var level := ""
## The name of a node in that scene to start at. Empty: where the player is there.
@export var spot := ""
## Told at the end of the game, if there is no next level.
@export_multiline var ending := "THE END"
@export var sound := "warp"

func _ready() -> void:
	body_entered.connect(func(who: Node3D):
		if not who.is_in_group("player"):
			return
		Sfx.play(sound)
		if level != "":
			Kit.go(level, spot)
		else:
			Kit.win(ending))
