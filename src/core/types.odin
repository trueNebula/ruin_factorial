package core

import rl "vendor:raylib"

Path :: string

Texture :: enum {
	UNKNOWN,
	TEST,
	PLAYER,
	TILE,
	ITEM,
	BLOCK,
	UI_HOTBAR,
	UI,
}

Font :: enum {
	UNKNOWN,
	MAIN,
	BOLD,
	MONO,
}

Anchor :: enum {
	BOTTOM_LEFT,
	CENTER,
	TOP_LEFT,
}

TileOffset :: [2]int

Keybinds :: struct {
	Up, Down, Left, Right:  rl.KeyboardKey,
	Inventory, Menu, Close: rl.KeyboardKey,
	Action, Interact:       rl.MouseButton,
}

InputAction :: enum {
	UP,
	DOWN,
	LEFT,
	RIGHT,
	INVENTORY,
	CLOSE,
	MENU,
}

MouseButton :: enum {
	LEFT,
	RIGHT,
}

WindowProps :: struct {
	width:     i32,
	height:    i32,
	title:     cstring,
	minWidth:  i32,
	minHeight: i32,
}

TileId :: enum {
	NONE,
	WATER,
	SAND,
	DIRT,
	GRASS,
	GRAVEL,
	STONE,
	SNOW,
}

// For debug rendering and colliders
Shape :: enum {
	RECTANGLE,
	CIRCLE,
}

BiomeId :: enum {
	NONE,
	WATER,
	DESERT,
	GRASSLANDS,
}

// BlockId :: enum {
// 	NONE,
// 	GRASS,
// }

BlockId :: distinct u32
ItemId :: distinct u32
RecipeId :: distinct u32

TweenCurve :: enum {
	NONE, // instant a->b
	LINEAR, // linear fade a->b
	EASE_IN, // ease-in fade a->b
	EASE_OUT, // ease-out fade a->b
	EASE_IN_OUT, // ease-in-out fade a->b
}

RangeInt :: struct {
	min: i32,
	max: i32,
}

Range :: struct {
	min: f32,
	max: f32,
}

ColliderType :: enum {
	RECTANGLE,
	CIRCLE,
}

ColliderLayer :: enum {
	PLAYER,
	PLAYER_HURT,
	ENEMY,
	ENEMY_HURT,
	WORLD,
	ITEM,
	INTERACT,
}

CollisionLayers :: bit_set[ColliderLayer]

Edges :: struct {
	left, top, right, bottom: f32,
}

Align :: enum {
	START,
	CENTER,
	END,
}

TextStyle :: struct {
	font:        Font,
	size:        f32,
	spacing:     f32,
	line_height: f32,
	color:       rl.Color,
	shadow:      Maybe(TextShadow),
	align:       Align,
}

TextShadow :: struct {
	offset: [2]f32,
	color:  rl.Color,
}

NineSlice :: struct {
	texture: Texture,
	rect:    rl.Rectangle,
	border:  Edges,
	scale:   int,
	mode:    enum {
		STRETCH,
		TILE,
	},
}

BlockFlag :: enum {
	UNBREAKABLE,
	DROP_SELF,
	DROP_CONTENTS,
}

BlockFlags :: bit_set[BlockFlag]

UiMenu :: enum {
	NONE,
	INVENTORY,
	STORAGE,
}

RecipeSource :: enum {
	INVENTORY,
	SMELTER,
}

Recipe :: struct {
	input:    []Item,
	output:   []Item,
	source:   RecipeSource,
	duration: f32,
}

InventoryError :: enum {
	NONE,
	NOT_ENOUGH,
	INVENTORY_FULL,
}
