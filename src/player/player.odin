package player

import "core:math/linalg"
import "src:core"
import "src:ecs"
import "src:input"
import "src:log"
import "src:repository"
import rl "vendor:raylib"

MAIN_PLAYER_REF :: core.PlayerRef {
	id = 1,
}
BASE_MOVEMENT_SPEED: f32 : 200.0
GOD_MODE_MULTIPLIER: f32 : 10.0
INVENTORY_SLOTS :: 40
PLAYER_BOXES := [?]core.CollisionBox {
	{type = .CIRCLE, size = {4, 0}, layer = {.PLAYER}, mask = {.WORLD, .INTERACT, .ITEM}},
}

SetupPlayer :: proc(world: ^ecs.World, repo: ^repository.Repository) {
	transform := core.Transform {
		x        = 0,
		y        = 0,
		rotation = 0,
		sizeX    = 1,
		sizeY    = 1,
	}

	sprite := core.Sprite {
		texture = .PLAYER,
		rect = {x = 0, y = 0, width = 16, height = 16},
		anchor = .CENTER,
	}

	animation := core.Animation {
		frames = make([]core.AnimationFrame, 2),
	}
	animation.frames[0] = {
		rect = {x = 0, y = 0, width = 16, height = 16},
		duration = 0.5,
	}
	animation.frames[1] = {
		rect = {x = 16, y = 0, width = 16, height = 16},
		duration = 0.5,
	}

	player := MAIN_PLAYER_REF
	velocity := core.Velocity{0, 0}

	camera := core.Camera {
		camera = rl.Camera2D {
			target = rl.Vector2{transform.x, transform.y},
			offset = core.GetScreenCenter(),
			zoom = 1.0 / 1,
			rotation = 0,
		},
	}

	collider := core.Collider {
		boxes = PLAYER_BOXES[:],
	}

	inventory := core.Inventory {
		slots = make([]core.Item, INVENTORY_SLOTS),
		size  = INVENTORY_SLOTS,
	}

	wood, _ := repository.Find(&repo.items, "base:wood")
	chest, _ := repository.Find(&repo.items, "base:chest")

	for &slot in inventory.slots {
		slot.id = wood
		slot.count = 2
	}

	inventory.slots[2] = {
		id    = chest,
		count = 1,
	}

	mouseItem := core.MouseItem{}

	log.Debug("Added inventory component: %+v", inventory)

	ecs.Add(
		world,
		transform,
		velocity,
		sprite,
		camera,
		player,
		inventory,
		mouseItem,
		collider,
		animation,
	)

	log.Debug("Added player with transform %+v and sprite %+v", transform, sprite)
}

PlayerInputSystem :: proc(world: ^ecs.World, frameInput: ^input.State) {
	ecs.Query2(world, frameInput, proc(player: ^core.PlayerRef, velocity: ^core.Velocity, userData: rawptr) {
		frameInput := cast(^input.State)userData
		if .UP in frameInput.actionHeld do velocity.y -= 1
		if .DOWN in frameInput.actionHeld do velocity.y += 1
		if .LEFT in frameInput.actionHeld do velocity.x -= 1
		if .RIGHT in frameInput.actionHeld do velocity.x += 1

		speedMultiplier := core.DEBUG.godMode ? GOD_MODE_MULTIPLIER : 1
		velocity^ = linalg.normalize0(velocity^) * BASE_MOVEMENT_SPEED * speedMultiplier
	})
}

CameraTransformSystem :: proc(world: ^ecs.World) {
	ecs.Query3(
		world,
		nil,
		proc(
			player: ^core.PlayerRef,
			camera: ^core.Camera,
			transform: ^core.Transform,
			userdata: rawptr,
		) {
			if rl.IsWindowResized() {
				camera.camera.offset = core.GetScreenCenter()
			}

			camera.camera.target = {transform.x, transform.y}
			camera.camera.zoom = core.GetWorldZoom()
		},
	)
}

GetPlayer :: proc(
	world: ^ecs.World,
	ref := MAIN_PLAYER_REF,
	tids: ..typeid,
) -> (
	components: ecs.ComponentSet,
	err: bool,
) {
	entityId := getPlayerId(world, ref)
	if entityId == 0 {
		return {}, true
	}

	return ecs.Get(world, entityId, ..tids), false
}

GetPlayerComponent :: proc(
	world: ^ecs.World,
	ref: core.PlayerRef,
	$T: typeid,
) -> (
	component: ^T,
	err: bool,
) {
	entityId := getPlayerId(world, ref)
	if entityId == 0 {
		return {}, true
	}

	return ecs.GetComponentForEntity(world, entityId, T)
}

@(private)
getPlayerId :: proc(world: ^ecs.World, ref := MAIN_PLAYER_REF) -> u32 {
	view := ecs.View1(world, core.PlayerRef)
	for entity in view {
		if entity.id == ref.id {
			return entity.id
		}
	}

	return 0
}

@(private)
getPlayerRef :: proc(world: ^ecs.World, id: u32) -> core.PlayerRef {
	entity, err := ecs.GetComponentForEntity(world, id, core.PlayerRef)
	if err {
		return {}
	}

	return entity^
}

TryAddToInventory :: proc(world: ^ecs.World, playerId: u32, itemId: u32) -> bool {
	// TODO: maybe figure out a way to use PlayerRef instead idk
	inventory, invErr := ecs.GetComponentForEntity(world, playerId, core.Inventory)

	if invErr {
		return false
	}

	item, itemErr := ecs.GetComponentForEntity(world, itemId, core.Item)

	if itemErr {
		return false
	}

	result := TryAddItem(inventory, item^)

	if result {
		log.Debug("Picked up item %+v! Inventory: %+v", item^, inventory^)
	}

	return result
}
