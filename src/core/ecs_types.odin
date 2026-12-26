package core

import rl "vendor:raylib"

EntityRef :: struct {
	id:  u32,
	gen: u32,
}

PlayerRef :: struct {
	id: u32,
}

Transform :: struct {
	x, y:         f32,
	rotation:     f32,
	sizeX, sizeY: f32,
}

Velocity :: rl.Vector2

Sprite :: struct {
	texture:          Texture,
	rect:             rl.Rectangle,
	anchor:           Anchor,
	offsetX, offsetY: f32,
}

AnimationFrame :: struct {
	rect:     rl.Rectangle,
	duration: f32,
}

Animation :: struct {
	frames: []AnimationFrame,
	index:  int,
	timer:  f32,
}

AnimationDestructor :: proc(data: rawptr) {
	animationPtr := cast(^Animation)data
	delete(animationPtr.frames)
	animationPtr.frames = nil
}

Camera :: struct {
	camera: rl.Camera2D,
}

Item :: struct {
	id:    ItemId,
	count: u16,
}

KeyedItem :: struct {
	item:  string,
	count: u16,
}

Inventory :: struct {
	slots: []Item,
	size:  int,
}

InventoryDestructor :: proc(data: rawptr) {
	inventoryPtr := cast(^Inventory)data
	delete(inventoryPtr.slots)
	inventoryPtr.slots = nil
}

MouseItem :: distinct Item

Health :: struct {
	current: int,
	max:     int,
}

Tint :: rl.Color

TintTween :: struct {
	destination: rl.Color,
	duration:    f32,
	timer:       f32,
	curve:       TweenCurve,
	reverse:     bool,
}

Drop :: struct {
	item:   string,
	qty:    RangeInt,
	weight: i32,
}

DropTable :: []Drop

Float :: struct {
	amplitude: f32,
	frequency: f32, // Hz
	timer:     f32,
}

Shadow :: enum {
	SMALL,
	LARGE,
}

CollisionBox :: struct {
	type:   ColliderType,
	size:   rl.Vector2, // "radius", centered on the position
	offset: rl.Vector2, // from the center position
	layer:  CollisionLayers, // which layers this collider is part of
	mask:   CollisionLayers, // which layers this collider interacts with
}

Collider :: struct {
	boxes: []CollisionBox,
}

ItemScatter :: struct {
	timer:    f32,
	duration: f32, // seconds
	velocity: rl.Vector2,
	gravity:  f32,
}

BlockConfig :: struct {
	ui:     UiMenu, // whether to use the storage or machine UI
	input:  ^Inventory,
	output: ^Inventory,
	entity: u32,
}
