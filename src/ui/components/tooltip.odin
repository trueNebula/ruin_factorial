package components

import "core:fmt"
import "core:strings"
import "src:core"
import "src:repository"
import "src:texture"
import "src:ui"
import rl "vendor:raylib"

Tooltip :: proc(uiMan: ^ui.UiManager, texMan: ^texture.TextureManager, item: ^repository.ItemDef) {
	core.Scope("ui.Tooltip")

	id := ui.MakeId(uiMan, "tooltip")
	fontData, _ := texture.GetFont(texMan, .MAIN)
	state, ok := &uiMan.state[id]
	wrapped: string

	if !ok {
		uiMan.state[id] = ui.TooltipState{}
		state = &uiMan.state[id]
	}
	cache := &state.(ui.TooltipState)
	if cache.descCacheKey != item.description {
		delete(cache.descCache)
		cache.descCache = strings.clone(
			core.FitText(item.description, InventorySlotCountStyle, fontData.resource, 288),
		)
		cache.descCacheKey = item.description
	}
	wrapped = cache.descCache

	if ui.Root(
		uiMan,
		"tooltip",
		.TOOLTIP,
		ui.Follow {
			pos = uiMan.mouse[ui.Space.SCREEN],
			pivot = core.BC,
			clamp = true,
			offset = {0, -9},
		},
	) {
		if ui.Box(
			uiMan,
			"tooltip_container",
			{
				layout = .COLUMN,
				size = {{.FIXED, 300}, {.FIT, 0}},
				background = ContainerNS,
				padding = pad(6),
				gap = 4,
			},
		) {
			ui.Label(
				uiMan,
				"tooltip_title",
				item.name,
				InventoryTitleStyle,
				{target = core.TR, pivot = core.TR},
			)
			ui.Label(
				uiMan,
				"tooltip_description",
				wrapped,
				InventorySlotCountStyle,
				{target = core.TR, pivot = core.TR},
			)
		}
	}
}

RecipeTooltip :: proc(
	uiMan: ^ui.UiManager,
	texMan: ^texture.TextureManager,
	repo: ^repository.Repository,
	recipe: ^core.Recipe,
) {
	core.Scope("ui.RecipeTooltip")

	id := ui.MakeId(uiMan, "recipetooltip")
	fontData, _ := texture.GetFont(texMan, .MAIN)
	state, ok := &uiMan.state[id]
	wrapped: string

	if !ok {
		uiMan.state[id] = ui.TooltipState{}
		state = &uiMan.state[id]
	}
	cache := &state.(ui.TooltipState)
	firstItem := recipe.output[0]
	item := repository.Get(&repo.items, firstItem.id)
	if cache.descCacheKey != item.description {
		delete(cache.descCache)
		cache.descCache = strings.clone(
			core.FitText(item.description, InventorySlotCountStyle, fontData.resource, 288),
		)
		cache.descCacheKey = item.description
	}
	wrapped = cache.descCache

	if ui.Root(
		uiMan,
		"recipetooltip",
		.TOOLTIP,
		ui.Follow {
			pos = uiMan.mouse[ui.Space.SCREEN],
			pivot = core.BC,
			clamp = true,
			offset = {0, -9},
		},
	) {
		if ui.Box(
			uiMan,
			"recipetooltip_container",
			{
				layout = .COLUMN,
				size = {{.FIXED, 300}, {.FIT, 0}},
				background = ContainerNS,
				padding = pad(6),
				gap = 4,
			},
		) {
			ui.Label(
				uiMan,
				"recipetooltip_title",
				item.name,
				InventoryTitleStyle,
				{target = core.TR, pivot = core.TR},
			)
			ui.Label(
				uiMan,
				"recipetooltip_description",
				wrapped,
				InventorySlotCountStyle,
				{target = core.TR, pivot = core.TR},
			)
			if ui.Box(
				uiMan,
				"recipetooltip_outputs",
				{
					size   = {{.GROW, 1}, {.FIXED, 16}},
					layout = .ROW,
					// background = ui.FlatBackground{fill = rl.GREEN},
				},
			) {
				ui.Label(
					uiMan,
					"recipetooltip_output_text",
					"Makes:",
					InventorySlotCountStyle,
					{target = core.BL, pivot = core.BL, offset = {0, 0}},
				)
				for output, idx in recipe.output {
					item := repository.Get(&repo.items, output.id)
					if ui.Box(
						uiMan,
						fmt.tprintf("recipetooltip_output_%u_itm", idx),
						{
							size = {{.FIXED, 16}, {.FIXED, 16}},
							background = ui.SpriteBackground {
								sprite = {texture = item.texture, rect = item.rect},
							},
						},
					) {
						ui.Label(
							uiMan,
							fmt.tprintf("recipetooltip_output_%u_cnt", idx),
							fmt.tprintf("x%d", output.count),
							InventorySlotCountStyle,
							{target = core.TR, pivot = core.TR, offset = {10, 2}},
						)
					}
				}
			}
		}
	}
}
