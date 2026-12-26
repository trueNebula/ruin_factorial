package tilemap

import "core:math"
import "src:core"
import "src:ecs"
import "src:log"
import "src:render"
import "src:repository"
import rl "vendor:raylib"

Tile :: struct {
	texture:  core.Texture,
	rect:     rl.Rectangle,
	anchor:   core.Anchor,
	useMask:  bool,
	edgeRect: rl.Rectangle,
	priority: int,
}

Edge :: struct {
	tiles:     [4]core.TileId,
	idx:       int,
	overWater: bool,
}

TileRepo :: map[core.TileId]Tile
Layer :: [core.ChunkSize]core.TileId
BlockLayer :: [core.ChunkSize]Block
DataLayer :: [core.ChunkSize]u8

Block :: struct {
	entity: u32,
	id:     core.BlockId,
	offset: core.TileOffset, // offset to the base block that this tile is a part of, used for multi-tile objs.
}

Chunk :: struct {
	x, y:   int,
	height: DataLayer,
	base:   Layer,
	blocks: BlockLayer,
}

ChunkMap :: map[[2]int]Chunk

TileManager :: struct {
	tileRepo: TileRepo,
	chunks:   ChunkMap,
	biomes:   BiomeList,
	seeds:    Seeds,
	repo:     ^repository.Repository,
}

CreateRepo :: proc() -> TileRepo {
	tileRepo := make(TileRepo)
	tileRepo[.DIRT] = Tile {
		texture = .TILE,
		rect = rl.Rectangle{x = 256, y = 32, width = 256, height = 256},
		anchor = .TOP_LEFT,
		useMask = true,
		edgeRect = rl.Rectangle{x = 256, y = 288, width = 224, height = 16},
		priority = 15,
	}

	tileRepo[.SAND] = Tile {
		texture = .TILE,
		rect = rl.Rectangle{x = 512, y = 32, width = 256, height = 256},
		anchor = .TOP_LEFT,
		useMask = true,
		edgeRect = rl.Rectangle{x = 512, y = 288, width = 224, height = 16},
		priority = 5,
	}

	tileRepo[.GRASS] = Tile {
		texture = .TILE,
		rect = rl.Rectangle{x = 0, y = 32, width = 256, height = 256},
		anchor = .TOP_LEFT,
		useMask = true,
		edgeRect = rl.Rectangle{x = 0, y = 288, width = 224, height = 16},
		priority = 20,
	}

	tileRepo[.WATER] = Tile {
		texture = .TILE,
		rect = rl.Rectangle{x = 0, y = 16, width = 16, height = 16},
		anchor = .TOP_LEFT,
		priority = 0,
	}

	tileRepo[.GRAVEL] = Tile {
		texture = .TILE,
		rect = rl.Rectangle{x = 64, y = 0, width = 16, height = 16},
		anchor = .TOP_LEFT,
		priority = 5,
	}

	tileRepo[.STONE] = Tile {
		texture = .TILE,
		rect = rl.Rectangle{x = 80, y = 0, width = 16, height = 16},
		anchor = .TOP_LEFT,
		priority = 25,
	}

	tileRepo[.SNOW] = Tile {
		texture = .TILE,
		rect = rl.Rectangle{x = 96, y = 0, width = 16, height = 16},
		anchor = .TOP_LEFT,
		priority = 30,
	}
	return tileRepo
}

MakeTileManager :: proc(repo: ^repository.Repository) -> TileManager {
	chunkMap := make(ChunkMap)
	tileMan := TileManager {
		tileRepo = CreateRepo(),
		chunks   = chunkMap,
		biomes   = CreateBiomes(),
		seeds    = CreateSeeds(),
		repo     = repo,
	}

	return tileMan
}

DrawTilemap :: proc(
	tileMan: ^TileManager,
	camera: rl.Camera2D,
	renMan: ^render.RenderManager,
	world: ^ecs.World,
) {
	for _, &chunk in tileMan.chunks {
		drawChunk(tileMan, &chunk, camera, renMan, world)
	}
}

MaybeGenerateNewChunks :: proc(
	tileMan: ^TileManager,
	camera: rl.Camera2D,
	renMan: ^render.RenderManager,
	world: ^ecs.World,
) {
	screenRect := core.GetScreenRect(camera)
	paddedScreenRect := PadChunkBoundingBox(screenRect, 1 * core.ChunkLenght)

	if core.DEBUG.drawChunkGenBounds {
		render.QueueRect(renMan, paddedScreenRect, rl.WHITE)
	}

	cameraCoords := core.GetPos(paddedScreenRect)
	chunkCoords := Screen2Chunk(cameraCoords)
	chunksCoveredHorizontal := math.ceil(
		paddedScreenRect.width / (core.ChunkLenght * core.TileSize),
	)
	chunksCoveredVertical := math.ceil(
		paddedScreenRect.height / (core.ChunkLenght * core.TileSize),
	)

	for y in 0 ..< chunksCoveredVertical {
		for x in 0 ..< chunksCoveredHorizontal {
			currChunkCoords := chunkCoords + rl.Vector2{x, y}
			currChunkHash := [2]int{int(currChunkCoords.x), int(currChunkCoords.y)}
			if _, ok := tileMan.chunks[currChunkHash]; ok {
				// chunk exists, skip
				continue
			}

			chunk := generateChunk(tileMan, int(currChunkCoords.x), int(currChunkCoords.y))
			tileMan.chunks[currChunkHash] = chunk
			chunkPtr := &tileMan.chunks[currChunkHash]
			// generateEdgesInChunk(tileMan, chunkPtr)
			generateBlocksInChunk(tileMan, world, chunkPtr)
		}
	}
}

ClearChunks :: proc(tileMan: ^TileManager) {
	for hash, chunk in tileMan.chunks {
		delete_key(&tileMan.chunks, hash)
	}
	clear_map(&tileMan.chunks)
}

Shutdown :: proc(tileMan: ^TileManager) {
	delete(tileMan.tileRepo)
	for hash, chunk in tileMan.chunks {
		delete_key(&tileMan.chunks, hash)
	}

	delete(tileMan.chunks)

	for biome in tileMan.biomes {
		delete(biome.gradient)
	}

	delete(tileMan.biomes)
}

@(private)
drawChunk :: proc(
	tileMan: ^TileManager,
	chunk: ^Chunk,
	camera: rl.Camera2D,
	renMan: ^render.RenderManager,
	world: ^ecs.World,
) {
	if chunk == nil {
		return
	}

	padding := 3 // tiles in each direction
	boundingBox := GetChunkBoundingBox(chunk)
	screenRect := core.GetScreenRect(camera)
	paddedScreenRect := PadChunkBoundingBox(screenRect, padding)

	if !rl.CheckCollisionRecs(boundingBox, paddedScreenRect) {
		return
	}

	if core.DEBUG.drawChunkBounds {
		render.QueueRect(renMan, boundingBox, rl.GRAY)
	}

	fromX := int(math.floor(paddedScreenRect.x / core.TileSize))
	fromY := int(math.floor(paddedScreenRect.y / core.TileSize))
	toX := int(math.ceil((paddedScreenRect.x + paddedScreenRect.width) / core.TileSize))
	toY := int(math.ceil((paddedScreenRect.y + paddedScreenRect.height) / core.TileSize))

	baseX := chunk.x * core.ChunkLenght
	baseY := chunk.y * core.ChunkLenght
	x0 := max(fromX - baseX, 0)
	x1 := min(toX - baseX, core.ChunkLenght - 1)
	y0 := max(fromY - baseY, 0)
	y1 := min(toY - baseY, core.ChunkLenght - 1)


	for tileY in y0 ..= y1 {
		for tileX in x0 ..= x1 {
			idx := tileY * core.ChunkLenght + tileX
			tile := chunk.base[idx]
			tileData, ok := tileMan.tileRepo[tile]

			if (!ok) {
				log.Warn(
					"Tried to access tile with id %v in tile repo, tile id doesnt exist!",
					tile,
				)
				continue
			}

			drawTile(tileMan, tileData, idx, chunk, renMan)
		}
	}

	for tileY in y0 ..= y1 {
		for tileX in x0 ..= x1 {
			idx := tileY * core.ChunkLenght + tileX
			block := chunk.blocks[idx]
			if block.offset != {} do continue
			if core.IsNone(block.id) do continue

			blockDef := repository.Get(&tileMan.repo.blocks, block.id)
			tileData := Tile {
				texture = blockDef.texture,
				anchor  = blockDef.anchor,
				rect    = blockDef.rect,
			}

			tint := rl.WHITE
			if tween, err2 := ecs.GetComponentForEntity(world, block.entity, core.TintTween);
			   !err2 {
				tint = core.DoTintTweenMath(tween^, tint)
			}

			drawTile(
				tileMan,
				tileData,
				idx,
				chunk,
				renMan,
				tint,
				/*asObject=*/
				true,
			)
		}
	}
}

@(private)
drawTile :: proc(
	tileMan: ^TileManager,
	tileData: Tile,
	idx: int,
	chunk: ^Chunk,
	renMan: ^render.RenderManager,
	tint: core.Tint = rl.WHITE,
	asObject: bool = false,
) {
	tex := tileData.texture
	dest := rl.Vector2 {
		f32(chunk.x * core.ChunkLenght + idx % core.ChunkLenght) * core.TileSize,
		f32(chunk.y * core.ChunkLenght + idx / core.ChunkLenght) * core.TileSize,
	}

	rect: rl.Rectangle

	if tileData.useMask {
		rect = {
			x      = tileData.rect.x + f32(i32(dest.x) %% i32(tileData.rect.width)),
			y      = tileData.rect.y + f32(i32(dest.y) %% i32(tileData.rect.height)),
			width  = core.TileSize,
			height = core.TileSize,
		}
	} else {
		rect = tileData.rect
	}

	if asObject {
		render.QueueSprite(
			renMan,
			tex,
			rect,
			dest,
			/*sortY=*/
			true,
			/*zoom=*/
			1.0,
			tint,
			/*anchor=*/
			tileData.anchor,
		)
	} else {
		render.QueueTile(
			renMan,
			tex,
			rect,
			dest,
			/*zoom=*/
			1.0,
			tint,
		)

		drawEdge(tileMan, renMan, chunk, idx, dest, tint)
	}
}

EdgeMaskRect :: rl.Rectangle {
	x      = 0,
	y      = 288,
	width  = 256,
	height = 16,
}

WaterEdgeMaskRect :: rl.Rectangle {
	x      = 256,
	y      = 288,
	width  = 256,
	height = 16,
}

@(private)
drawEdge :: proc(
	tileMan: ^TileManager,
	renMan: ^render.RenderManager,
	chunk: ^Chunk,
	idx: int,
	dest: rl.Vector2,
	tint: core.Tint,
) {
	half :: core.TileSize / 2

	for edge in getEdgesForTile(tileMan, chunk, idx) {
		if edge.idx == 0 do break

		t := edge.tiles
		uniform := t[0] == t[1] && t[0] == t[2] && t[0] == t[3]
		size := uniform ? f32(core.TileSize) : f32(half)
		count := uniform ? 1 : 4

		for q in 0 ..< count {
			tile := edge.tiles[q]
			tileData := tileMan.tileRepo[tile]
			offset := rl.Vector2{f32(q % 2), f32(q / 2)} * half
			maskRect := getEdgeMaskRectForTile(tile, edge.overWater)
			src := rl.Rectangle {
				maskRect.x + f32(edge.idx) * core.TileSize + offset.x,
				maskRect.y + offset.y,
				size,
				size,
			}

			ground := tileData.rect
			tint := rl.Color{u8(ground.x / 16), u8(ground.y / 16), u8(ground.width / 16), 255}

			append(
				&renMan.edge,
				render.DrawCommand {
					texture = tileData.texture,
					src = src,
					dest = dest + half + offset,
					zoom = 1.0,
					tint = tint,
				},
			)
		}
	}
}

@(private)
getEdgeMaskRectForTile :: proc(edge: core.TileId, overWater: bool) -> rl.Rectangle {
	if overWater do return WaterEdgeMaskRect
	#partial switch edge {
	case:
		return EdgeMaskRect
	}
}
