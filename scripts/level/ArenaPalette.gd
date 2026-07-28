class_name ArenaPalette
extends RefCounted
## Fixed 8-bit arena colors for procedural blocks.

const BACKGROUND := Color("16182a")
const PLATFORM_BROWN := Color("8b5a36")
const PLATFORM_GREEN := Color("6b9e4a")
const PLATFORM_WHITE := Color("e8e0c8")
const WORLD_BORDER := Color("050508") # near-black hard map edge
const HAZARD_RED := Color("d94f4f")
const SPRING_PINK := Color("e86b9a")
const MOVING_PLATFORM := Color("5a7d8b") # slate teal — distinct from static blocks
const LADDER := Color("c49a3c") # wood/ochre rungs
const HUD_TEXT := Color("ece0c7")
const CHASER := Color("c45cff")

const PLATFORM_COLORS := [
	PLATFORM_BROWN,
	PLATFORM_GREEN,
	PLATFORM_WHITE,
]

## Dark retro backdrops that keep bright fighter squares readable.
const RETRO_BACKGROUNDS := [
	Color("16182a"), # navy
	Color("1a1520"), # grape
	Color("102018"), # pine
	Color("201810"), # cocoa
	Color("181820"), # slate
	Color("221016"), # wine
	Color("0e1c22"), # deep teal
	Color("1c140e"), # umber
]


static func random_platform_color(rng: RandomNumberGenerator) -> Color:
	return PLATFORM_COLORS[rng.randi_range(0, PLATFORM_COLORS.size() - 1)]


static func random_background_color(rng: RandomNumberGenerator) -> Color:
	return RETRO_BACKGROUNDS[rng.randi_range(0, RETRO_BACKGROUNDS.size() - 1)]
