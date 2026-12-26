package ecs

import "core:slice"
import "src:core"
import "src:log"
// v1.0.0

import "base:runtime"
import "core:fmt"
import "core:mem"
import "core:reflect"

Entity :: struct {
	id: u32,
}

MAX_ENTITIES :: 1_000_000

World :: struct {
	archetypes: [dynamic]^Archetype,
	entities:   map[u32]EntityRecord,
	meta:       map[typeid]ComponentMeta,
	nextId:     u32,
	idQueue:    [dynamic]u32,
	arena:      mem.Arena,
	batch:      BatchManager,
	setup:      [dynamic]SystemWithRepo,
	tick:       [dynamic]System,
}

CreateWorld :: proc() -> World {
	world := World {
		archetypes = make([dynamic]^Archetype),
		entities = make(map[u32]EntityRecord),
		meta = make(map[typeid]ComponentMeta),
		nextId = 1,
		batch = BatchManager {
			additions = make(map[u32][dynamic]Component),
			deletions = make(map[u32][dynamic]typeid),
			addQueue = make([dynamic]BatchAddCommand),
			deleteQueue = make([dynamic]BatchDeleteCommand),
			addEntityQueue = make([dynamic]BatchAddEntityCommand),
			deleteEntityQueue = make([dynamic]BatchDeleteEntityCommand),
		},
	}

	info := type_info_of(Component)
	#partial switch variant in info.variant.(runtime.Type_Info_Named).base.variant {
	case runtime.Type_Info_Union:
		for variantInfo, idx in variant.variants {
			meta := ComponentMeta {
				bit  = idx,
				size = variantInfo.size,
			}

			if variantInfo.id == core.Inventory {
				meta.destructor = core.InventoryDestructor
			}

			if variantInfo.id == core.Animation {
				meta.destructor = core.AnimationDestructor
			}

			world.meta[variantInfo.id] = meta
		}
	}

	return world
}

USE_BATCHING :: true

Add :: proc(world: ^World, components: ..Component) -> u32 {
	entityId := getNextId(world)
	if USE_BATCHING {
		return addEntity(world, &world.batch, entityId, components)
	} else {
		return addInternal(world, entityId, components)
	}
}

Delete :: proc(world: ^World, entityId: u32) {
	if USE_BATCHING {
		deleteEntity(world, &world.batch, entityId)
	} else {
		append(&world.idQueue, entityId)
		deleteInternal(world, entityId)
	}
}

Get :: proc(world: ^World, entityId: u32, tids: ..typeid) -> ComponentSet {
	componentSet := MakeComponentSet(allocator = context.temp_allocator)

	for tid, idx in tids {
		data, err := getComponentRaw(world, entityId, tid)
		if (err) {
			log.Warn(
				"Tried getting component %+v on entity %+v, but entity does not have said component!",
				tid,
				entityId,
			)
			continue
		}

		component := new(Component, context.temp_allocator)
		reflect.set_union_variant_type_info(component^, type_info_of(tid))
		mem.copy(component, data, reflect.size_of_typeid(tid))
		ComponentSetAdd(&componentSet, component)

	}

	return componentSet
}

GetAllForEntity :: proc(world: ^World, entityId: u32) -> ComponentSet {
	componentSet := MakeComponentSet(allocator = context.temp_allocator)
	record := world.entities[entityId]
	if record == {} do return componentSet
	components := getComponentsFromMask(&record.archetype.mask)

	for tid in components {
		data, err := getComponentRaw(world, entityId, tid)
		if (err) {
			log.Warn(
				"Tried getting component %+v on entity %+v, but entity does not have said component!",
				tid,
				entityId,
			)
			continue
		}

		component := new(Component, context.temp_allocator)
		reflect.set_union_variant_type_info(component^, type_info_of(tid))
		mem.copy(component, data, reflect.size_of_typeid(tid))
		ComponentSetAdd(&componentSet, component)
	}

	return componentSet
}

GetComponentForEntity :: proc(world: ^World, entityId: u32, $T: typeid) -> (ptr: ^T, err: bool) {
	data, error := getComponentRaw(world, entityId, T)
	if error {
		return nil, true
	}
	return cast(^T)data, false
}

AddComponent :: proc(world: ^World, entityId: u32, component: Component) {
	if USE_BATCHING {
		addComponentToEntity(&world.batch, entityId, component)
	} else {
		addComponentInternal(world, entityId, component)
	}
}

DeleteComponent :: proc(world: ^World, entityId: u32, tid: typeid) {
	if USE_BATCHING {
		deleteComponentFromEntity(&world.batch, entityId, tid)
	} else {
		deleteComponentInternal(world, entityId, tid)
	}
}

FrameEnd :: proc(world: ^World) {
	batch := &world.batch

	executeEntityDeletionCommands(world, batch)
	processDeletionsIntoCommands(world, batch)
	executeDeletionCommands(world, batch)

	executeEntityAdditionCommands(world, batch)
	processAdditionsIntoCommands(world, batch)
	executeAdditionCommands(world, batch)

	clear(&batch.deleteEntityQueue)
	clear(&batch.deletions)
	clear(&batch.deleteQueue)

	clear(&batch.addEntityQueue)
	clear(&batch.addQueue)
	clear(&batch.additions)

	free_all(context.temp_allocator)
}

Initial :: proc(world: ^World) {
	batch := &world.batch
	processAdditionsIntoCommands(world, batch)
	executeAdditionCommands(world, batch)
	clear(&batch.additions)
	clear(&batch.addQueue)
}

ClearWorld :: proc(world: ^World) {
	runAllDestructors(world)
	for arch in world.archetypes {
		clear(&arch.entities)

		for column in arch.columns {
			clear(&arch.columns[column])
		}

		clear(&arch.columns)
	}

	clear(&world.archetypes)
	clear(&world.entities)
	clear(&world.idQueue)
	world.nextId = 1
	clear(&world.setup)
	clear(&world.tick)
}

EndWorld :: proc(world: ^World) {
	runAllDestructors(world)
	for arch in world.archetypes {
		delete(arch.entities)

		for column in arch.columns {
			delete(arch.columns[column])
		}

		delete(arch.columns)
		free(arch)
	}

	cleanupBatch(&world.batch)
	delete(world.archetypes)
	delete(world.entities)
	delete(world.meta)
	delete(world.idQueue)
	delete(world.setup)
	delete(world.tick)
}

@(private)
addInternal :: proc(world: ^World, entityId: u32, components: []Component) -> u32 {
	mask := computeMask(world, components)
	arch := getOrCreateArchetype(world, &mask)

	for &component in components {
		tid := reflect.union_variant_typeid(component)
		addToColumn(world, arch, tid, &component)
	}

	record := EntityRecord {
		archetype = arch,
		row       = len(arch.entities),
	}
	world.entities[entityId] = record
	append(&arch.entities, entityId)
	return 0
}

// TODO: this is broken for a mass-death event
@(private)
deleteInternal :: proc(world: ^World, entityId: u32) {
	record := getRecord(world, entityId)
	removeFromColumns(world, record.archetype, record.row)
	swapRecordRow(world, record.archetype, entityId)
	removeFromEntities(world, record.archetype, entityId)
}

@(private)
addComponentInternal :: proc(world: ^World, entityId: u32, component: Component) {
	record := getRecord(world, entityId)
	arch := record.archetype
	tid := reflect.union_variant_typeid(component)
	srcTids := getComponentsFromMask(&arch.mask)
	append(&srcTids, tid)
	dstMask := computeMask(world, srcTids[:])
	dstArch := getOrCreateArchetype(world, &dstMask)
	component := component

	moveData(world, arch, dstArch, record.row)
	addToColumn(world, dstArch, tid, &component)

	// Remove old record and swap row info
	swapRecordRow(world, arch, entityId)

	// Add new record
	newRecord := EntityRecord {
		archetype = dstArch,
		row       = len(dstArch.entities),
	}
	world.entities[entityId] = newRecord
	append(&dstArch.entities, entityId)
}

@(private)
deleteComponentInternal :: proc(world: ^World, entityId: u32, tid: typeid) {
	record := getRecord(world, entityId)
	arch := record.archetype
	srcTids := getComponentsFromMask(&arch.mask)

	found := false
	for srcTid, idx in srcTids {
		if srcTid == tid {
			found = true
			ordered_remove(&srcTids, idx)
			break
		}
	}

	if !found do return

	dstMask := computeMask(world, srcTids[:])
	dstArch := getOrCreateArchetype(world, &dstMask)
	moveData(world, arch, dstArch, record.row)

	// Remove old record and swap row info
	swapRecordRow(world, arch, entityId)

	// Add new record
	newRecord := EntityRecord {
		archetype = dstArch,
		row       = len(dstArch.entities),
	}
	world.entities[entityId] = newRecord
	append(&dstArch.entities, entityId)
}

@(private)
getNextId :: proc(world: ^World) -> u32 {
	if len(world.idQueue) == 0 {
		assert(world.nextId != MAX_ENTITIES + 1, "Tried to create more entities than allowed!")
		id := world.nextId
		world.nextId += 1
		return id
	}

	id := world.idQueue[0]
	ordered_remove(&world.idQueue, 0)
	return id
}

@(private)
runDestructors :: proc(world: ^World, src, dst: ^Archetype, entities: []u32) {
	srcTids := getComponentsFromMask(&src.mask)
	dstTids := getComponentsFromMask(&dst.mask)

	for tid in srcTids {
		meta := world.meta[tid]
		if meta.destructor == nil do continue
		if slice.contains(dstTids[:], tid) do continue

		column := src.columns[tid]
		for entityId in entities {
			row := world.entities[entityId].row
			meta.destructor(&column[row * meta.size])
		}
	}
}

@(private)
runAllDestructors :: proc(world: ^World) {
	for arch in world.archetypes {
		for tid in arch.columns {
			meta := world.meta[tid]
			if meta.destructor == nil do continue

			column := arch.columns[tid]
			for row in 0 ..< len(arch.entities) {
				meta.destructor(&column[row * meta.size])
			}
		}
	}
}
