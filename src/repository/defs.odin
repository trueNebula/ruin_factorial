package repository

import "src:core"
import "src:log"
import rl "vendor:raylib"

ItemDef :: struct {
	key:         string,
	name:        string,
	description: string,
	texture:     core.Texture,
	rect:        rl.Rectangle,
}

NoneItemDef :: ItemDef {
	texture = .ITEM,
	rect    = {0, 0, 16, 16},
}

BlockDef :: struct {
	key:      string,
	health:   int,
	drops:    core.DropTable,
	texture:  core.Texture,
	anchor:   core.Anchor,
	flags:    core.BlockFlags,
	tiles:    []core.TileOffset,
	rect:     rl.Rectangle,
	collider: core.Collider,
	storage:  int,
}

NoneBlockDef :: BlockDef {
	health  = 1,
	texture = .BLOCK,
	rect    = {0, 0, 16, 16},
}

RecipeDef :: struct {
	key:      string,
	input:    []core.KeyedItem,
	output:   []core.KeyedItem,
	source:   core.RecipeSource,
	duration: f32,
	recipe:   core.Recipe, // resolved on read
}

KeyedItem2Item :: proc(repo: ^Repository, keyedItem: ^core.KeyedItem) -> core.Item {
	id, err := Find(&repo.items, keyedItem.item)
	if err do return {}

	return {id = id, count = keyedItem.count}
}

@(private)
resolveRecipeItems :: proc(repo: ^Repository, def: ^RecipeDef) {
	input := make([dynamic]core.Item, allocator(repo))
	output := make([dynamic]core.Item, allocator(repo))

	for &i in def.input {
		append(&input, KeyedItem2Item(repo, &i))
	}
	for &i in def.output {
		append(&output, KeyedItem2Item(repo, &i))
	}

	recipe := core.Recipe {
		input    = input[:],
		output   = output[:],
		source   = def.source,
		duration = def.duration,
	}
	def.recipe = recipe
}

@(private)
sortRecipeBySource :: proc(repo: ^Repository, def: ^RecipeDef) {
	if def.source not_in repo.recipesBySource {
		repo.recipesBySource[def.source] = make([dynamic]^core.Recipe, allocator(repo))
	}
	append(&repo.recipesBySource[def.source], &def.recipe)
}

GetRecipesBySource :: proc(repo: ^Repository, source: core.RecipeSource) -> []^core.Recipe {
	if source not_in repo.recipesBySource {
		log.Warn("Tried getting recipes by source %s that doesn't exist!", source)
		return nil
	}

	return repo.recipesBySource[source][:]
}
