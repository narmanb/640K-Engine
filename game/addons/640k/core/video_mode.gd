@tool
class_name VideoMode
extends Resource
## One pretend video card: a palette, and how it fills in the colours between.
##
## To make your own: paint a small picture that holds every colour you want (one
## pixel each is enough, 256 at most), right-click in the FileSystem dock,
## Create New > Resource > VideoMode, fill it in, and save it. Then use
## Project > Tools > "640K: Work out palettes" and add it to game.tres.

## What the options menu calls it.
@export var name := "MY COLORS"
## A picture with every colour in it.
@export var palette: Texture2D
## How strongly in-between colours turn into dots. 0 gives flat areas.
@export_range(0.0, 1.0) var dither := 0.55
## Which dot patterns are allowed: 2 is only half and half, 4 is quarters, 0 is
## any mixture. Small palettes look tidier with 2 or 4.
@export_range(0, 8) var patterns := 0
## What it costs to mix two colours that are far apart. High is calmer, low gets
## closer to the true colour with more visible dots.
@export_range(0.0, 1.0) var noise := 0.3
## Pushes the picture towards stronger colours first. Helps small palettes.
@export_range(0.5, 2.0) var saturation := 1.0
## Worked out from the palette by the tool. Leave it alone.
@export var table: Texture2D

## The palette as a list of different colours, darkest corner first as painted.
func colors() -> PackedColorArray:
	var out := PackedColorArray()
	if palette == null:
		return out
	var pic := palette.get_image()
	if pic.is_compressed():
		pic.decompress()
	pic.convert(Image.FORMAT_RGB8)
	var seen := {}
	for y in pic.get_height():
		for x in pic.get_width():
			var c := pic.get_pixel(x, y)
			if not seen.has(c) and out.size() < 256:
				seen[c] = true
				out.append(c)
	return out
