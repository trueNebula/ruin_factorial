package tilemap

import "core:math"
import "core:strconv"
import "core:strings"
import "src:core"
import "src:log"
import "src:neb_utils"
import "src:repository"
import "src:tilemap"
import rl "vendor:raylib"

Chunk2World :: proc(chunk: ^Chunk) -> rl.Vector2 {
	return {
		f32(chunk.x) * core.ChunkLenght * core.TileSize,
		f32(chunk.y) * core.ChunkLenght * core.TileSize,
	}
}

GetChunkBoundingBox :: proc(chunk: ^Chunk) -> rl.Rectangle {
	coords := Chunk2World(chunk)
	return {
		x = coords.x,
		y = coords.y,
		width = core.ChunkLenght * core.TileSize,
		height = core.ChunkLenght * core.TileSize,
	}
}

PadChunkBoundingBox :: proc(rect: rl.Rectangle, tileCnt: int) -> rl.Rectangle {
	growSize := f32(tileCnt) * core.TileSize
	return {
		x = rect.x - growSize,
		y = rect.y - growSize,
		width = rect.width + 2 * growSize,
		height = rect.height + 2 * growSize,
	}
}

Coords2Hash :: proc(x, y: int) -> string {
	xBuf: [32]u8
	yBuf: [32]u8
	xStr := strconv.write_int(
		xBuf[:],
		i64(x),
		/*base=*/
		10,
	)
	yStr := strconv.write_int(
		yBuf[:],
		i64(y),
		/*base=*/
		10,
	)

	return strings.concatenate({xStr, ";", yStr})
}

Hash2Coords :: proc(hash: string) -> (xCoord, yCoord: int) {
	tokens := strings.split(hash, ";", context.temp_allocator)
	x, xOk := strconv.parse_int(tokens[0], 10)
	y, yOk := strconv.parse_int(tokens[1], 10)

	if (!xOk) {
		log.Warn(
			"Could not parse coordinate from hash %v! Defaulting to value 0 for x.",
			tokens[0],
		)
		x = 0
	}

	if (!yOk) {
		log.Warn(
			"Could not parse coordinate from hash %v! Defaulting to value 0 for y.",
			tokens[1],
		)
		y = 0
	}

	return x, y
}

Screen2World :: proc {
	Screen2WorldVec,
	Screen2WorldFloat,
}

Screen2WorldFloat :: #force_inline proc(pos: f32) -> f32 {
	return f32(math.floor(pos / core.TileSize))
}

Screen2WorldVec :: #force_inline proc(pos: rl.Vector2) -> rl.Vector2 {
	return {Screen2WorldFloat(pos.x), Screen2WorldFloat(pos.y)}
}

World2Chunk :: #force_inline proc(pos: rl.Vector2) -> rl.Vector2 {
	chunkX := int(math.floor(pos.x / core.ChunkLenght))
	chunkY := int(math.floor(pos.y / core.ChunkLenght))

	return {f32(chunkX), f32(chunkY)}
}

World2Tile :: #force_inline proc(pos: rl.Vector2) -> rl.Vector2 {
	chunkX := int(pos.x) % core.ChunkLenght
	chunkY := int(pos.y) % core.ChunkLenght

	if chunkX < 0 do chunkX += core.ChunkLenght
	if chunkY < 0 do chunkY += core.ChunkLenght

	return {f32(chunkX), f32(chunkY)}
}

Screen2Chunk :: #force_inline proc(pos: rl.Vector2) -> rl.Vector2 {
	return World2Chunk(Screen2World(pos))
}

Screen2Tile :: #force_inline proc(pos: rl.Vector2) -> rl.Vector2 {
	return World2Tile(Screen2World(pos))
}

Screen2TileIdx :: #force_inline proc(pos: rl.Vector2) -> int {
	return Tile2Idx(World2Tile(Screen2World(pos)))
}

Tile2Idx :: #force_inline proc(pos: rl.Vector2) -> int {
	return int(pos.x) + int(pos.y) * core.ChunkLenght
}

Tile2World :: #force_inline proc(idx: int, chunkX, chunkY: int) -> rl.Vector2 {
	chunkPos := rl.Vector2 {
		f32(chunkX) * core.ChunkLenght * core.TileSize,
		f32(chunkY) * core.ChunkLenght * core.TileSize,
	}

	tileX := f32(idx % core.ChunkLenght)
	tileY := f32(idx / core.ChunkLenght)

	return {chunkPos.x + tileX * core.TileSize, chunkPos.y + tileY * core.TileSize}
}

GetChunkAtScreenPos :: #force_inline proc(tileMan: ^TileManager, pos: rl.Vector2) -> ^Chunk {
	worldPos := Screen2World(pos)
	hash := [2]int{int(worldPos.x), int(worldPos.y)}
	if chunk, ok := &tileMan.chunks[hash]; ok {
		return chunk
	}

	log.Warn("Tried getting unloaded chunk at screen pos %v!", pos)

	return nil
}

GetChunkAtWorldPos :: #force_inline proc(tileMan: ^TileManager, pos: rl.Vector2) -> ^Chunk {
	hash := [2]int{int(pos.x), int(pos.y)}
	if chunk, ok := &tileMan.chunks[hash]; ok {
		return chunk
	}

	log.Warn("Tried getting unloaded chunk at world pos %v!", pos)

	return nil
}

GetChunkAtPos :: #force_inline proc(tileMan: ^TileManager, pos: rl.Vector2) -> ^Chunk {
	hash := [2]int{int(pos.x), int(pos.y)}
	if chunk, ok := &tileMan.chunks[hash]; ok {
		return chunk
	}

	log.Warn("Tried getting chunk at invalid world pos %v!", pos)

	return nil
}

GetTileAtWorldPos :: #force_inline proc(
	tileMan: ^TileManager,
	pos: rl.Vector2,
) -> (
	core.TileId,
	^Block,
) {
	chunk := GetChunkAtPos(
		tileMan,
		{
			math.floor(pos.x / (core.ChunkLenght * core.TileSize)),
			math.floor(pos.y / (core.ChunkLenght * core.TileSize)),
		},
	)
	idx := Tile2Idx(World2Tile(pos))

	if chunk == nil {
		return .NONE, {}
	}

	return chunk.base[idx], &chunk.blocks[idx]
}

GetTileAtScreenPos :: #force_inline proc(
	tileMan: ^TileManager,
	pos: rl.Vector2,
) -> (
	core.TileId,
	^Block,
) {
	worldPos := Screen2World(pos)
	chunk := GetChunkAtPos(
		tileMan,
		{math.floor(worldPos.x / core.ChunkLenght), math.floor(worldPos.y / core.ChunkLenght)},
	)

	if chunk == nil {
		return .NONE, {}
	}

	idx := Tile2Idx(World2Tile(worldPos))
	return chunk.base[idx], &chunk.blocks[idx]
}

GetTileSeed :: proc(seed: u64, chunkX, chunkY: int, idx: int) -> u64 {
	h := seed
	h = neb_utils.Mix64(h ~ u64(u32(chunkX)))
	h = neb_utils.Mix64(h ~ u64(u32(chunkY)))
	h = neb_utils.Mix64(h ~ u64(idx))
	return h
}

GetTileOffsetFromWorldPos :: proc(
	tileMan: ^TileManager,
	pos: rl.Vector2,
	x, y: int,
) -> (
	core.TileId,
	^Block,
	u8,
) {
	tileX := int(math.floor(pos.x / core.TileSize)) + x
	tileY := int(math.floor(pos.y / core.TileSize)) + y

	chunkX := int(math.floor(f32(tileX) / core.ChunkLenght))
	chunkY := int(math.floor(f32(tileY) / core.ChunkLenght))

	chunk := GetChunkAtPos(tileMan, {f32(chunkX), f32(chunkY)})
	if chunk == nil do return .NONE, nil, 0

	idx :=
		(tileX - chunkX * core.ChunkLenght) +
		(tileY - chunkY * core.ChunkLenght) * core.ChunkLenght

	return chunk.base[idx], &chunk.blocks[idx], chunk.height[idx]
}

GetTileNeighbor :: proc(
	tileMan: ^TileManager,
	chunk: ^Chunk,
	idx: int,
	dx, dy: int,
	pos: rl.Vector2,
) -> (
	core.TileId,
	u8,
) {
	x := idx % core.ChunkLenght + dx
	y := idx / core.ChunkLenght + dy

	if x >= 0 && x < core.ChunkLenght && y >= 0 && y < core.ChunkLenght {
		n := y * core.ChunkLenght + x
		return chunk.base[n], chunk.height[n]
	}

	id, _, h := GetTileOffsetFromWorldPos(tileMan, pos, dx, dy)
	return id, h
}

GetMultiTileCenter :: proc(pos: rl.Vector2, def: ^repository.BlockDef) -> rl.Vector2 {
	switch def.anchor {
	case .CENTER:
		return pos + core.TileSize / 2
	case .TOP_LEFT:
		maxR: f32 = 0
		maxB: f32 = 0
		for offset in def.tiles {
			maxR = max(maxR, f32(offset.x))
			maxB = max(maxB, f32(offset.y))
			return {pos.x + core.TileSize * (maxR + 1) / 2, pos.y + core.TileSize * maxB / 2}
		}
	case .BOTTOM_LEFT:
		maxR: f32 = 0
		maxT: f32 = 0
		for offset in def.tiles {
			maxR = max(maxR, f32(offset.x))
			maxT = min(maxT, f32(offset.y))
			return {pos.x + core.TileSize * (maxR + 1) / 2, pos.y + core.TileSize * (maxT + 1) / 2}
		}
	}
	return pos + core.TileSize / 2
}
