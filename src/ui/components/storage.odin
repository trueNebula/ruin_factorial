package components

import "core:fmt"
import "src:core"
import "src:repository"
import "src:texture"
import "src:ui"
import rl "vendor:raylib"

Storage :: proc(
	uiMan: ^ui.UiManager,
	repo: ^repository.Repository,
	texMan: ^texture.TextureManager,
	props: InventoryProps,
) -> (
	clickedIdx: Maybe(int),
	mouseButton: Maybe(core.MouseButton),
) {
	core.Scope("ui.Storage")

	hoveredItem: core.ItemId
	clickedIdx = nil
	mouseButton = nil
	slotCnt := len(props.slots)
	rows := ui.GridRows(slotCnt, 10)
	maxStorageHeight := f32(17 * 10 + 5) * 2
	storageHeight := min(f32(17 * rows + 5) * 2, maxStorageHeight)

	if ui.Root(
		uiMan,
		"storage",
		.MENU,
		ui.Screen{placement = {target = core.CC, pivot = core.CC, offset = {0, 0}}},
	) {
		if ui.Box(
			uiMan,
			"storage_container",
			{
				layout = .COLUMN,
				size = {{.FIXED, 350}, {.FIXED, storageHeight}},
				background = ContainerNS,
				padding = pad(6),
				gap = 2,
			},
		) {
			for row in 0 ..< rows {
				if ui.Row(uiMan, fmt.tprintf("storage_row_%d", row), row, 2, slotSize) {
					start, end := ui.RowBounds(row, slotCnt, 10)
					for idx in start ..< end {
						slot := props.slots[idx]
						if response, open := InteractiveSlot(uiMan, repo, slot, "storage", idx);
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
