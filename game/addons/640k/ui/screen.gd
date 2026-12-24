class_name KitScreen
extends RefCounted
## One layer of the interface: a menu, a page of story, a map of your own. Show
## it with Kit.ui.open(...). The world stands still while one is open.

var ui: KitUi
var t := 0.0
var fresh := true

func enter() -> void: pass
func leave() -> void: pass
## front is true for the topmost screen, the only one that should read controls.
func tick(_dt: float, _front: bool) -> void: pass
func draw() -> void: pass

func close() -> void:
	ui.close(self)

func ok() -> bool:
	return Pad.hit("kit_ok")

func back() -> bool:
	return Pad.hit("kit_back") or Pad.hit("kit_pause")
