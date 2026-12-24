class_name Sign
extends StaticBody3D
## Something to read: a sign, a book, a grave, a very talkative vase. Give the
## node a CollisionShape3D and something to look at.

@export var heading := "IT SAYS"
## An empty line starts a new page.
@export_multiline var words := "NOTHING IMPORTANT."

func hint() -> String:
	return "{use}: READ"

func use(_who: Node) -> void:
	Kit.read(heading, words)
