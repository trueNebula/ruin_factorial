package components

import "core:fmt"
import "core:math"
import "src:core"
import "src:repository"
import "src:texture"
import "src:ui"
import rl "vendor:raylib"

@(private)
slotSize :: 32
@(private)
countOffset :: rl.Vector2{-3, 2}

Item :: proc(
	uiMan: ^ui.UiManager,
	repo: ^repository.Repository,
	slot: core.Item,
	prefix: string = "",
	idx: int = 0,
) {
	opts := ui.BoxOpts {
		size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
	}
	if !core.IsNone(slot.id) {
		itemDef := repository.Get(&repo.items, slot.id)
		opts.background = ui.SpriteBackground {
			sprite = {texture = itemDef.texture, rect = itemDef.rect},
		}
	}
	if ui.Box(uiMan, fmt.tprintf("%s_%d_itm", prefix, idx), opts) {
		if !core.IsNone(slot.id) || slot.count > 0 {
			ui.Label(
				uiMan,
				fmt.tprintf("%s_%d_cnt", prefix, idx),
				fmt.tprint(slot.count),
				InventorySlotCountStyle,
				{target = core.TR, pivot = core.TR, offset = countOffset},
			)
		}
	}
}

Slot :: proc(
	uiMan: ^ui.UiManager,
	repo: ^repository.Repository,
	slot: core.Item,
	prefix: string = "",
	idx: int = 0,
) {
	slotPrefix := fmt.tprintf("%s_slot", prefix)
	if ui.Box(
		uiMan,
		fmt.tprintf("%s_%d", slotPrefix, idx),
		{size = {{.FIXED, slotSize}, {.FIXED, slotSize}}, background = ContainerSlotSprite},
	) {
		Item(uiMan, repo, slot, slotPrefix)
	}
}

InteractiveSlot :: proc(
	uiMan: ^ui.UiManager,
	repo: ^repository.Repository,
	slot: core.Item,
	prefix: string = "",
	idx: int = 0,
) -> (
	response: ui.Response,
	open: bool,
) {
	response, open = ui.ClickableBox(
		uiMan,
		fmt.tprintf("%s_slot_%d", prefix, idx),
		{size = {{.FIXED, slotSize}, {.FIXED, slotSize}}, background = ContainerSlotSprite},
	)
	if open {
		opts := ui.BoxOpts {
			size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
		}

		if !core.IsNone(slot.id) {
			itemDef := repository.Get(&repo.items, slot.id)
			opts.background = ui.SpriteBackground {
				sprite = {texture = itemDef.texture, rect = itemDef.rect},
			}
		}

		if ui.Box(uiMan, fmt.tprintf("%s_slot_%d_itm", prefix, idx), opts) {
			core.Scope("ui.Inventory.count")

			if !core.IsNone(slot.id) || slot.count > 0 {
				ui.Label(
					uiMan,
					fmt.tprintf("%s_slot_%d_cnt", prefix, idx),
					fmt.tprint(slot.count),
					InventorySlotCountStyle,
					{target = core.TR, pivot = core.TR, offset = countOffset},
				)
			}

			if response.hovered {
				ui.Scrim(uiMan, fmt.tprintf("%s_slot_%d_scrim", prefix, idx))
			}
		}
	}

	return
}

ConfirmButton :: proc(uiMan: ^ui.UiManager, prefix: string = "") -> (clicked: bool) {
	response, open := ui.ClickableBox(
		uiMan,
		fmt.tprintf("%s_btn_container", prefix),
		{size = {{.FIXED, slotSize}, {.FIXED, slotSize}}},
	)
	if open {
		btnSlotSprite := RisenContainerSlotSprite
		iconSprite := TickSprite

		if response.active {
			btnSlotSprite = ContainerSlotSprite
			iconSprite = TickPressedSprite
		}
		if ui.Box(
			uiMan,
			fmt.tprintf("%s_btn_container", prefix),
			{size = {{.FIXED, slotSize}, {.FIXED, slotSize}}, background = btnSlotSprite},
		) {
			if ui.Box(
				uiMan,
				fmt.tprintf("%s_btn_icon", prefix),
				{size = {{.FIXED, slotSize}, {.FIXED, slotSize}}, background = iconSprite},
			) {
				if response.hovered && !response.active {
					ui.Scrim(uiMan, fmt.tprintf("%s_btn_scrim", prefix), color = ui.DIM_SCRIM)
				}
			}}
	}

	return response.clicked
}

@(private)
searchHeight :: 30
@(private)
searchPadding :: 4

SearchBar :: proc(
	uiMan: ^ui.UiManager,
	texMan: ^texture.TextureManager,
	prefix: string = "",
) -> (
	query: string,
	hasChanged: bool,
) {
	hasChanged = false
	response, open := ui.ClickableBox(
		uiMan,
		fmt.tprintf("%s_search", prefix),
		{
			size = {{.GROW, 1}, {.FIXED, searchHeight}},
			background = DarkContainerNS,
			padding = pad(searchPadding),
		},
	)
	if open {} 	// TODO: implemnet

	return "", false
}

SpriteButton :: proc(
	uiMan: ^ui.UiManager,
	sprite: ui.SpriteBackground,
	pressedSprite: ui.SpriteBackground,
	size: f32,
	prefix: string = "",
	disabled: bool = false,
) -> bool {
	response, open := ui.ClickableBox(
		uiMan,
		fmt.tprintf("%s_btn_container", prefix),
		{size = {{.FIXED, size}, {.FIXED, size}}},
	)
	if open {
		iconSprite := response.active && !disabled ? pressedSprite : sprite
		tint := (response.hovered && !response.active) || disabled ? core.HALF_BLACK : rl.WHITE

		if ui.Box(
			uiMan,
			fmt.tprintf("%s_btn_icon", prefix),
			{size = {{.FIXED, size}, {.FIXED, size}}, background = iconSprite, tint = tint},
		) {}
	}

	return response.clicked && !disabled
}
