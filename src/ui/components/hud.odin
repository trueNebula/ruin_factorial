package components

import "src:core"
import "src:repository"
import "src:ui"

HotbarProps :: struct {
	slots: []core.Item,
}

Hotbar :: proc(uiMan: ^ui.UiManager, repo: ^repository.Repository, props: HotbarProps) {
	core.Scope("ui.Hotbar")

	if ui.Root(
		uiMan,
		"hotbar",
		.HUD,
		ui.Screen{placement = {target = core.BC, pivot = core.BC, offset = {0, 0}}},
	) {
		if ui.Box(
			uiMan,
			"hotbar_container",
			{
				layout = .ROW,
				size = {{.FIXED, 350}, {.FIXED, 44}},
				background = ContainerNS,
				padding = pad(6),
				gap = 2,
			},
		) {
			for slot, idx in props.slots {
				Slot(uiMan, repo, slot, "hotbar", idx)
			}
		}
	}
}
