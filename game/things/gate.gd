class_name Gate
extends Door
## Bars that no key fits. A lever somewhere lifts them.

func hint() -> String:
	return "" if is_open else "{use}: LOOK"

func use(_who: Node) -> void:
	if not is_open:
		Kit.say("NO KEYHOLE. A CHAIN RUNS OFF INTO THE WALL.")
		Sfx.play("clang", 0.8, self, -6.0)
