package player

import "core:fmt"
import "core:slice"
import "src:core"
import "src:log"

MAX_STACK_SIZE :: 9999

TryAddItem :: proc(inventory: ^core.Inventory, item: core.Item) -> (added: bool) {
	item := item
	for &slot in inventory.slots {
		if item.count == 0 do break
		if slot.id != item.id do continue

		toFillStack := MAX_STACK_SIZE - slot.count
		if toFillStack <= 0 do continue

		toAdd := min(toFillStack, item.count)
		slot.count += toAdd
		item.count -= toAdd
		added = true
	}

	for &slot in inventory.slots {
		if item.count == 0 do break
		if !core.IsNone(slot.id) do continue

		toAdd := min(MAX_STACK_SIZE, item.count)
		slot.id = item.id
		slot.count = toAdd
		item.count -= toAdd
		added = true
	}

	return item.count == 0
}

OnInventorySlotClicked :: proc(
	inventory: ^core.Inventory,
	idx: int,
	mouseItem: ^core.MouseItem,
	alternate: bool,
) {
	slot := inventory.slots[idx]

	swap :: proc(
		mouseItem: ^core.MouseItem,
		slot: core.Item,
		inventory: ^core.Inventory,
		idx: int,
	) {
		tmp := mouseItem
		inventory.slots[idx] = {tmp.id, tmp.count}
		mouseItem^ = {slot.id, slot.count}
	}


	if alternate {
		// RMB
		if core.IsNone(mouseItem.id) && !core.IsNone(slot.id) {
			if slot.count == 1 do swap(mouseItem, slot, inventory, idx)
			else {
				mouseSlotQty := slot.count / 2 if slot.count % 2 == 0 else slot.count / 2 + 1
				mouseItem^ = {slot.id, mouseSlotQty}
				inventory.slots[idx].count -= mouseSlotQty
			}
		}
	} else {
		// LMB	
		if mouseItem.id != slot.id {
			swap(mouseItem, slot, inventory, idx)
		} else {
			total := mouseItem.count + slot.count
			if total <= MAX_STACK_SIZE {
				inventory.slots[idx].count = total
				mouseItem^ = {}
			} else {
				inventory.slots[idx].count = MAX_STACK_SIZE
				mouseItem.count = total - MAX_STACK_SIZE
			}
		}
	}
}

HasEnough :: proc(inventory: ^core.Inventory, enoughOf: core.Item) -> bool {
	enoughCnt := int(enoughOf.count)
	for item in inventory.slots {
		if enoughCnt <= 0 do return true
		if item.id == enoughOf.id {
			enoughCnt -= int(item.count)
		}
	}
	return false
}

TryTakeItem :: proc(inventory: ^core.Inventory, toTake: core.Item) -> (ok: bool) {
	takeCnt := int(toTake.count)
	for &item in inventory.slots {
		if item.id != toTake.id do continue

		takeCnt -= int(item.count)
		if item.count <= toTake.count {
			item.count = 0
			item.id = 0
		} else {
			item.count -= toTake.count
		}

		if takeCnt <= 0 do return true
	}

	return false
}


Craft :: proc(inventory: ^core.Inventory, recipe: ^core.Recipe) -> (err: core.InventoryError) {
	invClone := slice.clone(inventory.slots)
	for item in recipe.input {
		if !HasEnough(inventory, item) {
			delete(inventory.slots)
			inventory.slots = invClone
			return .NOT_ENOUGH
		}
		TryTakeItem(inventory, item)
	}

	for item in recipe.output {
		if !TryAddItem(inventory, item) {
			delete(inventory.slots)
			inventory.slots = invClone
			return .INVENTORY_FULL
		}
	}

	delete(invClone)
	return .NONE
}
