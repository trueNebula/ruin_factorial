package animation

import "src:core"
import "src:ecs"

AnimationSystem :: proc(world: ^ecs.World) {
	dt := core.FrameTime()

	view := ecs.View2(world, core.Animation, core.Sprite)

	for entity in view {
		anim := entity.c1
		sprite := entity.c2

		anim.timer += dt
		if anim.timer >= anim.frames[anim.index].duration {
			anim.timer -= anim.frames[anim.index].duration
			anim.index += 1

			if anim.index >= len(anim.frames) do anim.index = 0
			sprite.rect = anim.frames[anim.index].rect
		}
	}
}
