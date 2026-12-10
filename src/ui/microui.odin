package ui

import "core:fmt"
import "src:core"
import "src:ecs"
import "src:input"
import "src:neb_structures"
import "src:repository"
import mu "vendor:microui"
import rl "vendor:raylib"

MuState :: struct {
	muCtx:        mu.Context,
	atlasTexture: rl.Texture2D,
	windowPos:    rl.Rectangle,
}

@(private = "file")
state: MuState
@(private = "file")
pixels: [][4]u8

InitMu :: proc() {
	pixels = make([][4]u8, mu.DEFAULT_ATLAS_WIDTH * mu.DEFAULT_ATLAS_HEIGHT)
	for alpha, i in mu.default_atlas_alpha {
		pixels[i] = {0xff, 0xff, 0xff, alpha}
	}
	defer delete(pixels)

	image := rl.Image {
		data    = raw_data(pixels),
		width   = mu.DEFAULT_ATLAS_WIDTH,
		height  = mu.DEFAULT_ATLAS_HEIGHT,
		mipmaps = 1,
		format  = .UNCOMPRESSED_R8G8B8A8,
	}

	ctx := &state.muCtx
	mu.init(ctx)
	ctx.text_width = mu.default_atlas_text_width
	ctx.text_height = mu.default_atlas_text_height
	state.atlasTexture = rl.LoadTextureFromImage(image)
	state.windowPos = {0, f32(rl.GetScreenHeight()) - 450, 350, 450}
}

FrameMu :: proc(
	frameInput: ^input.State,
	pos: rl.Vector2,
	entityId: u32,
	entitySet: ecs.ComponentSet,
	repo: ^repository.Repository,
) {
	update(frameInput)
	debug(pos)
	if core.DEBUG_SHOW_ENTITY_DATA {
		entity(entityId, entitySet, repo)
	}
	end()
}

ShutdownMu :: proc() {
	rl.UnloadTexture(state.atlasTexture)
}

InputMu :: proc(frameInput: ^input.State) {
	if !core.DEBUG.showWindow {
		return
	}

	ctx := &state.muCtx

	mouse_pos := [2]i32{rl.GetMouseX(), rl.GetMouseY()}
	mu.input_mouse_move(ctx, mouse_pos.x, mouse_pos.y)
	mu.input_scroll(ctx, 0, i32(rl.GetMouseWheelMove() * -30))

	@(static) buttons_to_key := [?]struct {
		rl_button: core.MouseButton,
		mu_button: mu.Mouse,
	}{{.LEFT, .LEFT}, {.RIGHT, .RIGHT}}

	if !rl.CheckCollisionPointRec(frameInput.mousePos, state.windowPos) {
		return
	}

	for button in buttons_to_key {
		if input.MaybeConsumeMouse(frameInput, button.rl_button) {
			mu.input_mouse_down(ctx, mouse_pos.x, mouse_pos.y, button.mu_button)
		} else if rl.IsMouseButtonReleased(cast(rl.MouseButton)button.rl_button) {
			mu.input_mouse_up(ctx, mouse_pos.x, mouse_pos.y, button.mu_button)
		}
	}
}

@(private = "file")
update :: proc(frameInput: ^input.State) {
	mu.begin(&state.muCtx)
	rl.BeginScissorMode(0, 0, rl.GetScreenWidth(), rl.GetScreenHeight())
}

@(private = "file")
end :: proc() {
	ctx := &state.muCtx
	mu.end(ctx)
	render(ctx)
	rl.EndScissorMode()
}

@(private = "file")
debug :: proc(pos: rl.Vector2) {
	@(static) opts := mu.Options{.NO_CLOSE, .NO_RESIZE, .NO_TITLE}
	ctx := &state.muCtx

	if (mu.window(ctx, "Debug Menu", rectangleToRect(state.windowPos), opts)) {
		window := mu.get_current_container(ctx)
		mu.layout_row(ctx, {300}, 0)
		mu.label(ctx, fmt.tprint("FPS:", rl.GetFPS()))
		mu.label(ctx, fmt.tprintf("Frametime: %3f", core.FrameTime() * 1000))

		mu.checkbox(ctx, "Draw Screen Bounds", &core.DEBUG.drawScreenBounds)
		mu.checkbox(ctx, "Draw Chunk Bounds", &core.DEBUG.drawChunkBounds)
		mu.checkbox(ctx, "Draw Chunk Generation Bounds", &core.DEBUG.drawChunkGenBounds)
		mu.checkbox(ctx, "Do Base Zoom Culling", &core.DEBUG.largerTilemapRendering)
		mu.checkbox(ctx, "Draw Colliders", &core.DEBUG.drawColliders)

		// mu.checkbox(ctx, "Do player collision", &u.DEBUG_OPTS.DO_PLAYER_COLLISION);
		mu.label(ctx, "Camera zoom")
		mu.slider(ctx, &core.DEBUG.zoom, -3, 3, 1)
		mu.label(ctx, "UI zoom")
		mu.slider(ctx, &core.DEBUG.uiZoom, -2, 2, 0.33)

		mu.checkbox(ctx, "God Mode", &core.DEBUG.godMode)
		mu.label(ctx, fmt.tprintf("Player pos: %2f %2f", pos.x, pos.y))
	}
}

ENTITY_WIDTH :: 340
ENTITY_HEIGHT :: 450

@(private = "file")
entity :: proc(id: u32, data: ecs.ComponentSet, repo: ^repository.Repository) {
	if len(data.data) == 0 do return
	ctx := &state.muCtx
	screenWidth := f32(rl.GetScreenWidth())
	screenHeight := f32(rl.GetScreenHeight())
	rect := rectangleToRect(
		rl.Rectangle {
			x = screenWidth - ENTITY_WIDTH,
			y = screenHeight - ENTITY_HEIGHT,
			width = ENTITY_WIDTH,
			height = ENTITY_HEIGHT,
		},
	)

	@(static) opts := mu.Options{.NO_CLOSE, .NO_RESIZE}

	if mu.window(ctx, "Entity Data", rect, opts) {
		mu.layout_row(ctx, {ENTITY_WIDTH}, 0)
		mu.label(ctx, fmt.tprintf("ID %d", id))
		for component in data.data {
			#partial switch v in component {
			case core.Transform:
				mu.label(ctx, "Transform")
				mu.label(ctx, fmt.tprintf("Pos: %2f %2f", v.x, v.y))
			case core.Velocity:
				mu.label(ctx, fmt.tprintf("Velocity: %2f %2f", v.x, v.y))
			case core.Sprite:
				mu.label(ctx, "Sprite")
				mu.label(ctx, fmt.tprintf("Texture: %v", v.texture))
				mu.label(ctx, fmt.tprintf("Anchor: %v", v.anchor))
				mu.label(ctx, fmt.tprintf("Offset: %0f %0f", v.offsetX, v.offsetY))
			case core.Health:
				mu.label(ctx, "Health")
				mu.label(ctx, fmt.tprintf("Current: %d Max: %d", v.current, v.max))
			case core.Item:
				key := repository.Get(&repo.items, v.id).key
				mu.label(ctx, "Item")
				mu.label(ctx, fmt.tprintf("%v", key))
				mu.label(ctx, fmt.tprintf("ID: %v Quantity: %d", v.id, v.count))
			case core.BlockId:
				mu.label(ctx, fmt.tprintf("Block: %v", v))
			}
		}
	}
}

@(private = "file")
render :: proc(ctx: ^mu.Context) {
	renderTexture :: proc(rect: mu.Rect, pos: [2]i32, color: mu.Color) {
		source := rl.Rectangle{f32(rect.x), f32(rect.y), f32(rect.w), f32(rect.h)}
		position := rl.Vector2{f32(pos.x), f32(pos.y)}

		rl.DrawTextureRec(state.atlasTexture, source, position, transmute(rl.Color)(color))
	}

	commandBacking: ^mu.Command

	for variant in mu.next_command_iterator(ctx, &commandBacking) {
		switch cmd in variant {
		case ^mu.Command_Text:
			pos := [2]i32{cmd.pos.x, cmd.pos.y}
			for char in cmd.str do if char & 0xc0 != 0x80 {
				r := min(int(char), 127)
				rect := mu.default_atlas[mu.DEFAULT_ATLAS_FONT + r]
				renderTexture(rect, pos, cmd.color)
				pos.x += rect.w
			}
		case ^mu.Command_Rect:
			rl.DrawRectangle(
				cmd.rect.x,
				cmd.rect.y,
				cmd.rect.w,
				cmd.rect.h,
				transmute(rl.Color)(cmd.color),
			)
		case ^mu.Command_Icon:
			rect := mu.default_atlas[cmd.id]
			x := cmd.rect.x + (cmd.rect.w - rect.w) / 2
			y := cmd.rect.y + (cmd.rect.h - rect.h) / 2
			renderTexture(rect, {x, y}, cmd.color)
		case ^mu.Command_Clip:
			rl.EndScissorMode()
			rl.BeginScissorMode(cmd.rect.x, cmd.rect.y, cmd.rect.w, cmd.rect.h)
		case ^mu.Command_Jump:
			unreachable()
		}
	}
}

@(private = "file")
rectangleToRect :: proc(rect: rl.Rectangle) -> mu.Rect {
	return {i32(rect.x), i32(rect.y), i32(rect.width), i32(rect.height)}
}
