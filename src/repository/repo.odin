package repository

import "core:encoding/json"
import "core:mem"
import "core:mem/virtual"
import "src:core"
import "src:log"

Repository :: struct {
	arena:           virtual.Arena,
	items:           Registry(ItemDef, core.ItemId),
	blocks:          Registry(BlockDef, core.BlockId),
	recipes:         Registry(RecipeDef, core.RecipeId),
	recipesBySource: RecipesBySource,
}

Registry :: struct($Def: typeid, $Id: typeid) {
	defs:  [dynamic]Def,
	byKey: map[string]Id,
}

@(private)
RecipesBySource :: map[core.RecipeSource][dynamic]^core.Recipe

MakeRepository :: proc() -> Repository {
	return {
		items = Registry(ItemDef, core.ItemId) {
			defs = make([dynamic]ItemDef),
			byKey = make(map[string]core.ItemId),
		},
		blocks = Registry(BlockDef, core.BlockId) {
			defs = make([dynamic]BlockDef),
			byKey = make(map[string]core.BlockId),
		},
		recipes = Registry(RecipeDef, core.RecipeId) {
			defs = make([dynamic]RecipeDef),
			byKey = make(map[string]core.RecipeId),
		},
		recipesBySource = make(RecipesBySource),
	}
}

Shutdown :: proc(repo: ^Repository) {
	virtual.arena_destroy(&repo.arena)
	delete(repo.items.defs)
	delete(repo.items.byKey)
	delete(repo.blocks.defs)
	delete(repo.blocks.byKey)
	delete(repo.recipes.defs)
	delete(repo.recipes.byKey)
	delete(repo.recipesBySource)
	delete(USER_UNMARSHALERS)
}

InitializeRepo :: proc(repo: ^Repository) {
	Register(&repo.items, "base:none_item", NoneItemDef)
	Register(&repo.blocks, "base:none_block", NoneBlockDef)

	initReader()
	readRepo(repo)
}

// Register a def by key
// Use when loading the entire repo
Register :: proc(reg: ^Registry($D, $I), key: string, def: D) -> (id: I, err: bool) {
	if key in reg.byKey {
		return {}, true
	}

	append(&reg.defs, def)
	reg.defs[len(reg.defs) - 1].key = key
	id = I(len(reg.defs) - 1)
	reg.byKey[key] = id

	return id, false
}

// Get id by key
// Use when resolving references, for example for a recipe needing the item id
Find :: proc(reg: ^Registry($D, $I), key: string) -> (id: I, err: bool) {
	if key not_in reg.byKey {
		return 0, true
	}

	return reg.byKey[key], false
}

// Get the def by id
// Use when you need the actual def data, such as getting the rect for an item id
Get :: proc(reg: ^Registry($D, $I), id: I) -> ^D {
	return &reg.defs[id]
}

@(private)
mustFind :: proc(reg: ^Registry($D, $I), key: string) -> I {
	id, err := Find(reg, key)
	if err {
		log.Err("Repository: Required id \"%v\" is missing.", id)
	}
	return id
}

@(private)
allocator :: proc(repo: ^Repository) -> mem.Allocator {
	return virtual.arena_allocator(&repo.arena)
}
