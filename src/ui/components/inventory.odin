package components

import "core:fmt"
import "src:core"
import "src:repository"
import "src:texture"
import "src:ui"
import rl "vendor:raylib"

InventoryProps :: struct {
	slots: []core.Item,
}

@(private)
invWidth :: 350
@(private)
invHeight :: 146
@(private)
invPadding :: 6
@(private)
slotSize :: 32

Inventory :: proc(
	uiMan: ^ui.UiManager,
	repo: ^repository.Repository,
	texMan: ^texture.TextureManager,
	props: InventoryProps,
) -> (
	clickedIdx: Maybe(int),
	mouseButton: Maybe(core.MouseButton),
) {
	core.Scope("ui.Inventory")

	hoveredItem: ^repository.ItemDef
	clickedIdx = nil
	mouseButton = nil
	rows := len(props.slots) / 10

	if ui.Root(
		uiMan,
		"inventory",
		.MENU,
		ui.Screen{placement = {target = core.BC, pivot = core.BC, offset = {0, 0}}},
	) {
		if ui.Box(
			uiMan,
			"inventory_container",
			{
				layout = .COLUMN,
				size = {{.FIXED, invWidth}, {.FIXED, invHeight}},
				background = ContainerNS,
				padding = pad(invPadding),
				gap = 2,
			},
		) {
			for row in 0 ..< rows {
				core.Scope("ui.Inventory.row")
				if ui.Box(
					uiMan,
					fmt.tprintf("inventory_row_%u", row),
					{layout = .ROW, gap = 2, size = {{.GROW, 1}, {.FIXED, slotSize}}},
				) {
					for slot, idx in props.slots[row * 10:(row + 1) * 10] {
						core.Scope("ui.Inventory.slot")

						if response, open := ui.ClickableBox(
							uiMan,
							fmt.tprintf("inventory_slot_%u", idx),
							{
								size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
								background = ContainerSlotSprite,
							},
						); open {
							opts := ui.BoxOpts {
								size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
							}

							if !core.IsNone(slot.id) {
								itemDef := repository.Get(&repo.items, slot.id)
								opts.background = ui.SpriteBackground {
									sprite = {texture = itemDef.texture, rect = itemDef.rect},
								}
								if response.hovered do hoveredItem = itemDef
							}

							if ui.Box(uiMan, fmt.tprintf("inventory_slot_%u_itm", idx), opts) {
								core.Scope("ui.Inventory.count")

								if !core.IsNone(slot.id) || slot.count > 0 {
									ui.Label(
										uiMan,
										fmt.tprintf("inventory_slot_%u_cnt", idx),
										fmt.tprint(slot.count),
										InventorySlotCountStyle,
										{target = core.TR, pivot = core.TR, offset = {-3, 2}},
									)
								}

								if response.hovered {
									ui.Scrim(uiMan, fmt.tprintf("inventory_slot_%u_scrim", idx))
								}

								if response.clicked {
									clickedIdx = row * 10 + idx
									mouseButton = .LEFT
								}

								if response.clickedR {
									clickedIdx = row * 10 + idx
									mouseButton = .RIGHT
								}
							}
						}
					}
				}
			}
		}
	}

	if hoveredItem != nil {
		Tooltip(uiMan, texMan, hoveredItem)
	}

	return
}

InventoryCraftingProps :: struct {
	recipes: []^core.Recipe,
}

@(private)
invCraftWidth :: 350
@(private)
invCraftHeight :: 350
@(private)
invCraftPadding :: 12
@(private)
invCraftSearchHeight :: 30
@(private)
invCraftSearchPadding :: 4
@(private)
invCraftBotHeight :: 40

InventoryCrafting :: proc(
	uiMan: ^ui.UiManager,
	repo: ^repository.Repository,
	texMan: ^texture.TextureManager,
	props: InventoryCraftingProps,
) {
	core.Scope("ui.InventoryCrafting")

	rows := len(props.recipes) / 5
	if len(props.recipes) % 5 != 0 do rows += 1
	hoveredRecipe: ^core.Recipe

	id := ui.MakeId(uiMan, "tooltip")
	_, ok := &uiMan.state[id]
	if !ok {
		uiMan.state[id] = ui.InvCraftState {
			selectedIdx = -1,
		}
	}
	selectedIdx := uiMan.state[id].(ui.InvCraftState).selectedIdx

	if ui.Root(
		uiMan,
		"invcraft",
		.MENU,
		ui.Screen{placement = {target = core.TC, pivot = core.TC, offset = {0, 0}}},
	) {
		if ui.Box(
			uiMan,
			"invcraft_container",
			{
				layout = .COLUMN,
				size = {{.FIXED, invCraftWidth}, {.FIXED, invCraftHeight}},
				background = ContainerNS,
				padding = pad(invCraftPadding),
				gap = 6,
			},
		) {

			if searchResponse, searchOpen := ui.ClickableBox(
				uiMan,
				"invcraft_search",
				{
					size = {{.GROW, 1}, {.FIXED, invCraftSearchHeight}},
					background = DarkContainerNS,
					padding = pad(invCraftSearchPadding),
				},
			); searchOpen {}
			if ui.Box(
				uiMan,
				"invcraft_top",
				{
					layout = .COLUMN,
					background = ui.FlatBackground{fill = {255, 0, 0, 255}},
					size = {{.GROW, 1}, {.GROW, 1}},
				},
			) {
				for row in 0 ..< rows {
					if ui.Box(
						uiMan,
						fmt.tprintf("invcraft_row_%u", row),
						{layout = .ROW, gap = 2, size = {{.GROW, 1}, {.FIXED, slotSize}}},
					) {
						for recipe, idx in props.recipes[row * 5:min(len(props.recipes), (row + 1) * 5)] {
							if response, open := ui.ClickableBox(
								uiMan,
								fmt.tprintf("invcraft_slot_%u", idx),
								{
									size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
									background = ContainerSlotSprite,
								},
							); open {
								item := recipe.output[0]
								itemDef := repository.Get(&repo.items, item.id)
								if response.hovered do hoveredRecipe = recipe

								if ui.Box(
									uiMan,
									fmt.tprintf("invcraft_slot_%u_itm", idx),
									{
										size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
										background = ui.SpriteBackground {
											sprite = {
												texture = itemDef.texture,
												rect = itemDef.rect,
											},
										},
									},
								) {
									ui.Label(
										uiMan,
										fmt.tprintf("invcraft_slot_%u_cnt", idx),
										fmt.tprint(item.count),
										InventorySlotCountStyle,
										{target = core.TR, pivot = core.TR, offset = {-3, 2}},
									)
								}

								if response.hovered {
									ui.Scrim(uiMan, fmt.tprintf("invcraft_slot_%u_scrim", idx))
								}
								if response.clicked {
									compState := uiMan.state[id].(ui.InvCraftState)
									compState.selectedIdx =
										-1 if compState.selectedIdx == idx else idx
									uiMan.state[id] = compState
								}
							}
						}
					}
				}
			}
			if ui.Box(
				uiMan,
				"invcraft_bot",
				{
					layout = .ROW,
					background = ui.FlatBackground{fill = {0, 255, 0, 255}},
					size = {{.GROW, 1}, {.FIXED, invCraftBotHeight}},
					align = .CENTER,
				},
			) {
				if selectedIdx != -1 {
					selectedRecipe := props.recipes[selectedIdx]
					if ui.Box(
						uiMan,
						"invcraft_bot_ingredients",
						{size = {{.GROW, 1}, {.FIXED, slotSize}}, gap = 4},
					) {
						for ingredient, idx in selectedRecipe.input {
							itemDef := repository.Get(&repo.items, ingredient.id)
							if ui.Box(
								uiMan,
								fmt.tprintf("invcraft_ing_%u", idx),
								{
									size = {{.FIXED, 32}, {.FIXED, 32}},
									background = ui.SpriteBackground {
										sprite = {texture = itemDef.texture, rect = itemDef.rect},
									},
								},
							) {
								ui.Label(
									uiMan,
									fmt.tprintf("invcraft_ing_%u_cnt", idx),
									fmt.tprint(ingredient.count),
									InventorySlotCountStyle,
									{target = core.TR, pivot = core.TR, offset = {-3, 2}},
								)
							}
						}
					}
					if confirmBtnResponse, confirmBtnOpen := ui.ClickableBox(
						uiMan,
						"invcraft_confim_btn_container",
						{size = {{.FIXED, slotSize}, {.FIXED, slotSize}}},
					); confirmBtnOpen {
						btnSlotSprite := RisenContainerSlotSprite
						iconSprite := TickSprite

						if confirmBtnResponse.active {
							btnSlotSprite = ContainerSlotSprite
							iconSprite = TickPressedSprite
						}
						if ui.Box(
							uiMan,
							"invcraft_confim_btn_container",
							{
								size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
								background = btnSlotSprite,
							},
						) {
							if ui.Box(
								uiMan,
								"invcraft_confirm_btn_icon",
								{
									size = {{.FIXED, slotSize}, {.FIXED, slotSize}},
									background = iconSprite,
								},
							) {
								if confirmBtnResponse.hovered && !confirmBtnResponse.active {
									ui.Scrim(
										uiMan,
										"invcraft_confim_btn_scrim",
										color = ui.DIM_SCRIM,
									)
								}
							}}
					}
				}
			}
		}
	}

	if hoveredRecipe != nil {
		RecipeTooltip(uiMan, texMan, repo, hoveredRecipe)
	}

	return
}
