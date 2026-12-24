package ui

import "src:core"

State :: union {
	InvCraftState,
	HotbarState,
	TooltipState,
}

HotbarState :: struct {
	selected: int,
}

TooltipState :: struct {
	titleCache:    string,
	titleCacheKey: string,
	descCache:     string,
	descCacheKey:  string,
}

InvCraftState :: struct {
	selectedIdx: int,
	page:        int,
}

GetState :: proc {
	GetStateById,
	GetStateByName,
}

GetStateById :: proc(uiMan: ^UiManager, $T: typeid, key: Id, init: T = {}) -> ^T {
	if state, ok := &uiMan.state[key]; ok {
		#partial switch &v in state {
		case T:
			return &v
		}
	}

	uiMan.state[key] = init
	state := &uiMan.state[key]
	return &state.(T)
}

GetStateByName :: proc(uiMan: ^UiManager, $T: typeid, name: string, init: T = {}) -> ^T {
	return GetStateById(uiMan, T, MakeId(uiMan, name), init)
}
