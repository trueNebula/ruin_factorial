package tilemap

import "base:runtime"
import "core:hash"
import "core:math/noise"
import "src:core"
import "src:ecs"
import "src:log"
import "src:loot"
import "src:neb_utils"
import "src:repository"
import "src:tilemap"
import rl "vendor:raylib"

HEIGHT_MAP: rl.RenderTexture2D
BIOME_MAP: rl.RenderTexture2D
BIOME_WARP: rl.RenderTexture2D
HEIGHT_SEED :: 6283573998654693917
BIOME_SEED :: 6283573998129693917
BIOME_WARP_SEED :: 2283573998129693917

Seeds :: struct {
	height: i64,
	biome:  i64,
	warp:   i64,
}

NoiseMapSettings :: struct {
	octaves:    int,
	frequency:  f32,
	amplitude:  f32,
	lacunarity: f32,
	gain:       f32,
}

HEIGHT_MAP_SETTINGS: NoiseMapSettings : {
	octaves = 3,
	frequency = 6 * 1.0 / 1000,
	amplitude = 1.0,
	lacunarity = 2.0,
	gain = 0.55,
}

BIOME_MAP_SETTINGS: NoiseMapSettings : {
	octaves = 2,
	frequency = 0.5 * 1.0 / 1000,
	amplitude = 1.0,
	lacunarity = 4.0,
	gain = 0.70,
}

BIOME_WARP_SETTINGS: NoiseMapSettings : {
	octaves = 2,
	frequency = 12 * 1.0 / 1000,
	amplitude = 1.0,
	lacunarity = 2.25,
	gain = 0.66,
}

WARP_STRENGTH :: 0.1

blockcounter := 0

GenerateWorld :: proc(tileMan: ^TileManager, rng: runtime.Random_Generator) {
	worldLength: int : 16

	seeds := Seeds {
		height = neb_utils.RandomI64(rng),
		biome  = neb_utils.RandomI64(rng),
		warp   = neb_utils.RandomI64(rng),
	}

	tileMan.seeds = seeds

	log.Debug("Seeds: Height = %v, Biome = %v, Warp = %v", seeds.height, seeds.biome, seeds.warp)
	log.Debug("Existing chunks: %v", len(tileMan.chunks))

	HEIGHT_MAP = rl.LoadRenderTexture(
		i32(core.ChunkLenght * worldLength),
		i32(core.ChunkLenght * worldLength),
	)
	BIOME_MAP = rl.LoadRenderTexture(
		i32(core.ChunkLenght * worldLength),
		i32(core.ChunkLenght * worldLength),
	)
	BIOME_WARP = rl.LoadRenderTexture(
		i32(core.ChunkLenght * worldLength),
		i32(core.ChunkLenght * worldLength),
	)

	for chunkY in -(worldLength / 2) ..= (worldLength / 2) {
		for chunkX in -(worldLength / 2) ..= (worldLength / 2) {
			hash := [2]int{chunkX, chunkY}
			chunk := generateChunk(tileMan, chunkX, chunkY)
			tileMan.chunks[hash] = chunk
		}
	}

	if (core.DEBUG_DRAW_CHUNK_NOISE_MAPS) {
		rl.ExportImage(rl.LoadImageFromTexture(HEIGHT_MAP.texture), "height_map.png")
		rl.ExportImage(rl.LoadImageFromTexture(BIOME_MAP.texture), "biome_map.png")
		rl.ExportImage(rl.LoadImageFromTexture(BIOME_WARP.texture), "warp.png")
	}
}

@(private)
generateChunk :: proc(tileMan: ^TileManager, x, y: int) -> Chunk {
	chunk := Chunk {
		x = x,
		y = y,
	}

	for tileIdx in 0 ..< core.ChunkSize {
		tileX := tileIdx % core.ChunkLenght
		tileY := tileIdx / core.ChunkLenght
		tile, height := generateTile(tileMan, tileX, tileY, x, y)
		chunk.base[tileIdx] = tile
		chunk.height[tileIdx] = height
	}

	return chunk
}

@(private)
generateTile :: proc(
	tileMan: ^TileManager,
	x, y: int,
	cX, cY: int,
) -> (
	tile: core.TileId,
	height: u8,
) {
	seeds := tileMan.seeds

	texX := x + cX * core.ChunkLenght
	texY := y + cY * core.ChunkLenght

	heightValue := fbmPixel(core.ToVector(texX, texY), seeds.height, HEIGHT_MAP_SETTINGS)
	biomeValue := fbmPixel(core.ToVector(texX, texY), seeds.biome, BIOME_MAP_SETTINGS)
	warp := fbmPixel(core.ToVector(texX, texY), seeds.warp, BIOME_WARP_SETTINGS)

	if (core.DEBUG_DRAW_CHUNK_NOISE_MAPS) {
		rl.BeginTextureMode(HEIGHT_MAP)
		hColor := rl.Color {
			u8(heightValue * 255),
			u8(heightValue * 255),
			u8(heightValue * 255),
			255,
		}
		rl.DrawPixel(i32(texX + 4 * core.ChunkLenght), i32(-texY + 4 * core.ChunkLenght), hColor)
		rl.EndTextureMode()

		rl.BeginTextureMode(BIOME_MAP)
		bColor := rl.Color{u8(biomeValue * 255), u8(biomeValue * 255), u8(biomeValue * 255), 255}
		rl.DrawPixel(i32(texX + 4 * core.ChunkLenght), i32(-texY + 4 * core.ChunkLenght), bColor)
		rl.EndTextureMode()

		rl.BeginTextureMode(BIOME_WARP)
		wColor := rl.Color{u8(warp * 255), u8(warp * 255), u8(warp * 255), 255}
		rl.DrawPixel(i32(texX + 4 * core.ChunkLenght), i32(-texY + 4 * core.ChunkLenght), wColor)
		rl.EndTextureMode()
	}

	warpedBiomeValue := biomeValue + (warp - 0.5) * WARP_STRENGTH
	biome := getBiomeFromValue(warpedBiomeValue, &tileMan.biomes)
	tile = getTileFromGradient(heightValue, &biome.gradient)
	height = u8(heightValue * 255)

	return tile, height
}

@(private)
generateNoisePixel :: proc(seed: i64, coords: rl.Vector2) -> f32 {
	return noise.noise_2d_improve_x(seed, {f64(coords.x), f64(coords.y)})
}

@(private)
fbmPixel :: proc(coords: rl.Vector2, seed: i64, settings: NoiseMapSettings) -> f32 {
	value: f32 = 0.0
	freq := settings.frequency
	amp := settings.amplitude

	for oct in 0 ..< settings.octaves {
		noiseVal := noise.noise_2d_improve_x(seed, {f64(freq * coords.x), f64(freq * coords.y)})
		value += amp * noiseVal
		value = clamp(value, -1, 1)
		freq *= settings.lacunarity
		amp *= settings.gain
	}

	/* -1 <= value <= 1 */
	/* We'll lerp it to be from 0 to 1 */
	return (value + 1) / 2
}

CreateSeeds :: proc() -> Seeds {
	return {
		height = neb_utils.RandomI64(),
		biome = neb_utils.RandomI64(),
		warp = neb_utils.RandomI64(),
	}
}

GenerateBlocks :: proc(tileMan: ^TileManager, world: ^ecs.World) {
	chk := &tileMan.chunks[{0, 0}]
	generateBlock(tileMan, world, chk, 4, true)

	chest, _ := repository.Find(&tileMan.repo.blocks, "base:chest")
	PlaceBlock(tileMan, world, chk, 64, chest)

	for _, &chunk in tileMan.chunks {
		generateBlocksInChunk(tileMan, world, &chunk)
	}

	log.Debug("Generated %v blocks.", blockcounter)
}

@(private)
generateBlocksInChunk :: proc(tileMan: ^TileManager, world: ^ecs.World, chunk: ^Chunk) {
	for _, idx in chunk.blocks {
		if chunk.base[idx] != .GRASS {
			continue
		}
		generateBlock(tileMan, world, chunk, idx)
	}
}

@(private)
generateBlock :: proc(
	tileMan: ^TileManager,
	world: ^ecs.World,
	chunk: ^Chunk,
	idx: int,
	force: bool = false,
) {
	tileSeed := GetTileSeed(u64(tileMan.seeds.height), chunk.x, chunk.y, idx)
	if chunk.blocks[idx].id != 0 do return
	if !(neb_utils.PercentChanceSeeded(5, tileSeed) || force) do return

	id, err := repository.Find(&tileMan.repo.blocks, "base:tree_pine_block")

	if err {
		return
	}

	PlaceBlock(tileMan, world, chunk, idx, id)
	blockcounter += 1
}

PlaceBlock :: proc(
	tileMan: ^TileManager,
	world: ^ecs.World,
	chunk: ^Chunk,
	idx: int,
	id: core.BlockId,
) {
	tilePos := Tile2World(idx, chunk.x, chunk.y)
	def := repository.Get(&tileMan.repo.blocks, id)
	components := make([dynamic]ecs.Component, context.temp_allocator)
	defer delete(components)

	append(&components, core.Health{current = def.health, max = def.health})
	append(&components, def.drops[:])
	append(&components, core.Transform{x = tilePos.x, y = tilePos.y, sizeX = 1, sizeY = 1})
	append(&components, def.collider)
	append(&components, id)

	if def.storage != 0 {
		inventory := core.Inventory {
			slots = make([]core.Item, def.storage),
			size  = def.storage,
		}
		for &slot in inventory.slots {
			slot.count = 2
			slot.id = 2
		}
		append(&components, inventory)
	}

	entity := ecs.Add(world, ..components[:])
	chunk.blocks[idx] = Block {
		entity = entity,
		id     = id,
	}

	for offset in def.tiles {
		_, offsetBlock, _ := GetTileOffsetFromWorldPos(tileMan, tilePos, offset.x, offset.y)
		if offsetBlock == nil {
			neighborChunkX := chunk.x
			neighborChunkY := chunk.y
			if offset.x > 0 do neighborChunkX += 1
			if offset.x < 0 do neighborChunkX -= 1
			if offset.y > 0 do neighborChunkY += 1
			if offset.y < 0 do neighborChunkY -= 1

			hash := [2]int{neighborChunkX, neighborChunkY}
			chunk := generateChunk(tileMan, neighborChunkX, neighborChunkY)
			tileMan.chunks[hash] = chunk
			_, offsetBlock, _ = GetTileOffsetFromWorldPos(tileMan, tilePos, offset.x, offset.y)
		}
		offsetBlock.entity = entity
		offsetBlock.id = id
		offsetBlock.offset = offset
	}
}

getEdgesForTile :: proc(tileMan: ^TileManager, chunk: ^Chunk, idx: int) -> [3]Edge {
	pos := Tile2World(idx, chunk.x, chunk.y)

	edges: [3]Edge
	cells: [4]core.TileId
	priorities: [4]int
	cells[0] = chunk.base[idx] // TL
	cells[1], _ = GetTileNeighbor(tileMan, chunk, idx, 1, 0, pos) // TR
	cells[2], _ = GetTileNeighbor(tileMan, chunk, idx, 0, 1, pos) // BL
	cells[3], _ = GetTileNeighbor(tileMan, chunk, idx, 1, 1, pos) // BR

	priorities[0] = tileMan.tileRepo[cells[0]].priority
	priorities[1] = tileMan.tileRepo[cells[1]].priority
	priorities[2] = tileMan.tileRepo[cells[2]].priority
	priorities[3] = tileMan.tileRepo[cells[3]].priority

	lowest := max(int)
	for cell, i in cells {
		if cell == .NONE do return {}
		priorities[i] = tileMan.tileRepo[cell].priority
		lowest = min(lowest, priorities[i])
	}

	last := lowest
	count := 0
	for {
		next := max(int)
		tile: core.TileId
		for p, i in priorities {
			if p > last && p < next do next, tile = p, cells[i]
		}
		if next == max(int) do break
		last = next


		edge := Edge{}
		mask := 0
		for p, i in priorities {
			if p >= next do mask |= 8 >> uint(i)
			if p < next && cells[i] == .WATER do edge.overWater = true
		}

		edge.idx = mask

		for q in 0 ..< 4 {
			for j in ([4]int{q, q ~ 1, q ~ 2, q ~ 3}) {
				if priorities[j] == next {
					edge.tiles[q] = cells[j]
					break
				}
			}
		}

		edges[count] = edge
		count += 1
	}

	return edges
}
