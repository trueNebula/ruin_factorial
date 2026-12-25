package components

import "core:fmt"
import "src:core"
import "src:player"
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

	hoveredItem: core.ItemId
	clickedIdx = nil
	mouseButton = nil
	slotCnt := len(props.slots)
	rows := ui.GridRows(slotCnt, 10)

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
				if ui.Row(uiMan, fmt.tprintf("inventory_row_%d", row), row, 2, slotSize) {
					start, end := ui.RowBounds(row, slotCnt, 10)
					for idx in start ..< end {
						core.Scope("ui.Inventory.slot")
						slot := props.slots[idx]

						if response, open := InteractiveSlot(uiMan, repo, slot, "inventory", idx);
						   open {
							if !core.IsNone(slot.id) && response.hovered {
								hoveredItem = slot.id
							}

							if response.clicked {
								clickedIdx = idx
								mouseButton = .LEFT
							}

							if response.clickedR {
								clickedIdx = idx
								mouseButton = .RIGHT
							}
						}
					}
				}
			}
		}
	}

	if !core.IsNone(hoveredItem) {
		Tooltip(uiMan, repo, texMan, hoveredItem)
	}

	return
}

InventoryCraftingProps :: struct {
	recipes: []^core.Recipe,
}

@(private)
invCraftWidth :: 362
@(private)
invCraftHeight :: 360
@(private)
invCraftPadding :: 12
@(private)
invCraftBotHeight :: 40
@(private)
invCraftCols :: 10
@(private)
invCraftPageSize :: invCraftCols * 7

InventoryCrafting :: proc(
	uiMan: ^ui.UiManager,
	repo: ^repository.Repository,
	texMan: ^texture.TextureManager,
	props: InventoryCraftingProps,
) -> ^core.Recipe {
	core.Scope("ui.InventoryCrafting")

	// slotCnt := len(props.recipes)
	slotCnt := invCraftPageSize
	lastPage := len(props.recipes) / invCraftPageSize
	rows := ui.GridRows(slotCnt, invCraftCols)
	hoveredRecipe: ^core.Recipe

	state := ui.GetState(
		uiMan,
		ui.InvCraftState,
		"invcraft",
		ui.InvCraftState{selectedIdx = -1, page = 0},
	)
	selectedIdx := state.selectedIdx
	page := state.page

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

			// TODO: add search bar
			searchQuery, searchChanged := SearchBar(uiMan, texMan, "invcraft")
			if ui.Box(
				uiMan,
				"invcraft_top",
				{layout = .COLUMN, size = {{.GROW, 1}, {.GROW, 1}}, gap = 2},
			) {
				for row in 0 ..< rows {
					if ui.Row(uiMan, fmt.tprintf("invcraft_row_%d", row), row, 2, slotSize) {
						start, end := ui.RowBounds(row, slotCnt, invCraftCols)
						end = min(end, len(props.recipes) - state.page * invCraftPageSize)
						for idx in start ..< end {
							recipe := props.recipes[state.page * invCraftPageSize + idx]
							if response, open := InteractiveSlot(
								uiMan,
								repo,
								recipe.output[0],
								"invcraft",
								idx,
							); open {
								if response.hovered do hoveredRecipe = recipe

								if response.clicked {
									state.selectedIdx = -1 if state.selectedIdx == idx else idx
								}
							}
						}
					}
				}
				if ui.Box(
					uiMan,
					"invcraft_pagebtns",
					{layout = .ROW, size = {{.GROW, 1}, {.FIT, 1}}, justify = .END},
				) {
					if ui.Box(uiMan, "invcraft_pagebtn_container", {layout = .ROW, gap = 2}) {
						if SpriteButton(
							uiMan,
							ArrowLeftSprite,
							ArrowLeftPressedSprite,
							slotSize / 2,
							"invcraft_prev",
							disabled = page == 0,
						) {
							state.page -= 1
						}
						if SpriteButton(
							uiMan,
							ArrowRightSprite,
							ArrowRightPressedSprite,
							slotSize / 2,
							"invcraft_next",
							disabled = page == lastPage,
						) {
							state.page += 1
						}
					}
				}
			}
			if ui.Box(
				uiMan,
				"invcraft_bot",
				{
					layout = .ROW,
					// background = ui.FlatBackground{fill = {0, 255, 0, 255}},
					size   = {{.GROW, 1}, {.FIXED, invCraftBotHeight}},
					align  = .CENTER,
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
							Item(uiMan, repo, ingredient, "invcraft_ing", idx)
						}
					}
					if ConfirmButton(uiMan, "invcraft_confirm") {
						return props.recipes[selectedIdx]
					}
				}
			}
		}
	}

	if hoveredRecipe != nil {
		RecipeTooltip(uiMan, repo, texMan, hoveredRecipe)
	}

	return nil
}

MouseItem :: proc(uiMan: ^ui.UiManager, repo: ^repository.Repository, item: core.Item) {
	if ui.Root(
		uiMan,
		"mouseitm",
		.MENU,
		ui.Follow{pos = uiMan.mouse[.SCREEN], pivot = core.CC, offset = {0, 2}},
		topmost = true,
	) {
		Item(uiMan, repo, item, "mouseitm")
	}
}
