package components

import "src:core"
import t "src:texture"
import "src:ui"
import rl "vendor:raylib"

InventorySlotCountStyle :: core.TextStyle {
	font = .MAIN,
	size = 11,
	spacing = t.MAIN_FONT_SPACING,
	line_height = 11,
	color = rl.WHITE,
	shadow = core.TextShadow{color = rl.BLACK, offset = {1, 1}},
}

InventoryTitleStyle :: core.TextStyle {
	font = .BOLD,
	size = 16,
	spacing = t.BOLD_FONT_SPACING,
	line_height = 16,
	color = rl.WHITE,
	shadow = core.TextShadow{color = rl.BLACK, offset = {1, 1}},
}

MenuButtonStyle :: core.TextStyle {
	font        = .MAIN,
	size        = 22,
	spacing     = t.MAIN_FONT_SPACING,
	line_height = 22,
	color       = rl.WHITE,
}

ContainerNS :: core.NineSlice {
	texture = .UI,
	rect    = {0, 0, 16, 16},
	scale   = 2,
	mode    = .STRETCH,
	border  = core.Edges{3, 3, 3, 3},
}

ContainerSlotSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {0, 16, 16, 16}},
}

DarkContainerNS :: core.NineSlice {
	texture = .UI,
	rect    = {16, 0, 16, 16},
	scale   = 2,
	mode    = .STRETCH,
	border  = core.Edges{3, 3, 3, 3},
}

RisenContainerSlotSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {16, 16, 16, 16}},
}

TickSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {0, 32, 16, 16}},
}
TickPressedSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {16, 32, 16, 16}},
}

CrossSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {32, 32, 16, 16}},
}
CrossPressedSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {48, 32, 16, 16}},
}

ArrowLeftSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {64, 32, 8, 8}},
}
ArrowLeftPressedSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {64, 40, 8, 8}},
}

ArrowRightSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {72, 32, 8, 8}},
}
ArrowRightPressedSprite :: ui.SpriteBackground {
	sprite = {texture = .UI, rect = {72, 40, 8, 8}},
}

@(private)
pad :: proc {
	padAll,
	padXY,
	padIndividual,
}

@(private)
padAll :: proc(amt: f32) -> core.Edges {
	return {amt, amt, amt, amt}
}

@(private)
padX :: proc(amt: f32) -> core.Edges {
	return {amt, 0, amt, 0}
}

@(private)
padY :: proc(amt: f32) -> core.Edges {
	return {0, amt, 0, amt}
}

@(private)
padXY :: proc(x, y: f32) -> core.Edges {
	return {x, y, x, y}
}

@(private)
padIndividual :: proc(l, t, r, b: f32) -> core.Edges {
	return {l, t, r, b}
}
