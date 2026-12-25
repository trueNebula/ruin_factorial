package engine

import "src:core"
import "src:ecs"
import "src:log"
import "src:player"
import "src:repository"
import "src:scene"
import "src:ui/components"

@(private)
buildMenuUi :: proc(engine: ^Engine) {
	switch components.MainMenu(engine.uiManager) {
	case .START:
		resetRng(engine, nil)
		scene.LoadScene(engine.sceneManager, .GAME)
	case .START_SEEDED:
		resetRng(engine, 6283573998654693917)
		scene.LoadScene(engine.sceneManager, .GAME)
	case .SETTINGS:
	case .EXIT:
	case .NONE:
	}
}

@(private)
buildGameUi :: proc(engine: ^Engine) {
	core.Scope("engine.buildGameUi")

	inventory, invErr := player.GetPlayerComponent(
		engine.world,
		player.MAIN_PLAYER_REF,
		core.Inventory,
	)
	mouseItem, mouseErr := player.GetPlayerComponent(
		engine.world,
		player.MAIN_PLAYER_REF,
		core.MouseItem,
	)
	if invErr || mouseErr {
		return
	}
	switch engine.uiManager.menu.ui {
	case .NONE:
		slots := inventory.slots[0:10]
		components.Hotbar(engine.uiManager, engine.repo, {slots = slots})
	case .INVENTORY:
		inventoryRecipes := repository.GetRecipesBySource(engine.repo, .INVENTORY)
		if recipe := components.InventoryCrafting(
			engine.uiManager,
			engine.repo,
			engine.textureManager,
			{recipes = inventoryRecipes},
		); recipe != nil {
			// TODO: add toast notification for these
			switch player.Craft(inventory, recipe) {
			case .NONE:
			case .NOT_ENOUGH:
				log.Debug("Not enough")
			case .INVENTORY_FULL:
				log.Debug("Full")
			}
		}

		clickedSlotIdx, mouseButton := components.Inventory(
			engine.uiManager,
			engine.repo,
			engine.textureManager,
			{slots = inventory.slots[:]},
		)
		if idx, ok := clickedSlotIdx.?; ok {
			player.OnInventorySlotClicked(
				inventory,
				idx,
				mouseItem,
				mouseButton.(core.MouseButton) == .RIGHT,
			)
		}

		if !core.IsNone(mouseItem.id) {
			components.MouseItem(engine.uiManager, engine.repo, cast(core.Item)mouseItem^)
		}
	case .STORAGE:
		storageInput, storageErr := ecs.GetComponentForEntity(
			engine.world,
			engine.uiManager.menu.entity,
			core.Inventory,
		)
		if storageErr do return
		clickedSlotInStorageIdx, mouseButtonInStorage := components.Storage(
			engine.uiManager,
			engine.repo,
			engine.textureManager,
			{slots = storageInput.slots[:]},
		)
		if idx, ok := clickedSlotInStorageIdx.?; ok {
			player.OnInventorySlotClicked(
				storageInput,
				idx,
				mouseItem,
				mouseButtonInStorage.(core.MouseButton) == .RIGHT,
			)
		}

		clickedSlotIdx, mouseButton := components.Inventory(
			engine.uiManager,
			engine.repo,
			engine.textureManager,
			{slots = inventory.slots[:]},
		)
		if idx, ok := clickedSlotIdx.?; ok {
			player.OnInventorySlotClicked(
				inventory,
				idx,
				mouseItem,
				mouseButton.(core.MouseButton) == .RIGHT,
			)
		}
	}
}
