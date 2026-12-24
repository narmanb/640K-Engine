extends KitScreen
## Who and what, scrolling up the way they always did. The licences at the end
## are for Godot itself: it is free, but asks to be named.

signal over
var lines: Array = []
var rest: Array = []   ## paragraphs still to be broken into lines; there are a great many
var up := 0.0          ## how far it has scrolled

func enter() -> void:
	rest = [Kit.info.title, Kit.info.subtitle, "", ""]
	rest += Array(Kit.info.credits.split("\n"))
	rest += ["", "", "MADE WITH", "The 640K Engine", "Godot Engine " + Engine.get_version_info().string, "", "", "", "THE SMALL PRINT", ""]
	rest += Array(Engine.get_license_text().split("\n"))
	rest += ["", "", "PARTS OF GODOT MADE BY OTHERS", ""]
	for c in Engine.get_copyright_info():
		rest.append(c.name)
		for p in c.parts:
			for who in p.copyright: rest.append("(c) " + who)
			rest.append("Licence: " + p.license)
		rest.append("")
	var texts := Engine.get_license_info()
	for k in texts:
		rest += ["", "THE " + k.to_upper() + " LICENCE", ""]
		rest += Array(texts[k].split("\n"))

func tick(dt: float, front: bool) -> void:
	up += dt * (16.0 if not front or not Input.is_action_pressed("kit_down") else 260.0)
	while rest.size() and lines.size() * 11 < up + ui.H + 60:
		lines.append_array(ui.wrap(KitUi.plain(rest.pop_front()).replace("\t", " "), 270))
	if (front and t > 0.3 and (ok() or back() or ui.tap != Vector2.INF)) or up > lines.size() * 11 + ui.H + 20:
		Sfx.play("menu_back")
		over.emit()

func draw() -> void:
	ui.box(0, 0, 320, ui.H, 44)
	for i in 60:
		var x := (hash(i) % 320 + int(t * (3 + i % 4))) % 320
		ui.box(x, hash(i * 7 + 3) % ui.H, 1, 1, [23, 24, 38][i % 3])
	for i in range(maxi(0, int((up - ui.H - 10) / 11)), mini(lines.size(), int(up / 11) + 1)):
		var s: String = lines[i]
		ui.text(160, ui.H - up + i * 11, s, 14 if i < 1 else (31 if s == s.to_upper() else 26), {"align": 1})
