extends Exit
## The way down, and the end of the sample. Says how it went.

func _ready() -> void:
	body_entered.connect(func(_who): ending = Kit.level.report()) # first, so that it is ready in time
	super()
