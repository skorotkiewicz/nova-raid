package main

import "core:math"

// The bright edge follows the damaged surface, including holes through the roof.
draw_bunkers :: proc(g: ^Game) {
	for &cover, i in g.bunkers {
		for &row, y in cover {
			for solid, x in row {
				if !solid {continue}
				c := 0x19bca6
				if y > 5 {c = 0x218fa2}
				if (x + 2 * y) % 13 < 2 {c = 0x3bdcb0}
				if y == 0 ||
				   !cover[y - 1][x] {c = 0xc8ffca} else if y == BUNKER_H - 1 || !cover[y + 1][x] {c = 0x145581} else if y < 3 || x == 0 || !row[x - 1] {c = 0x65ffbf}
				box(bunker_left(i) + x, BUNKER_Y + y, 1, 1, c)
			}
		}
	}
}

draw_saucer :: proc(g: ^Game) {
	if g.ufo_bonus > 0 {
		text(int(g.bonus_x) - 14, 32 + int(9 * g.ufo_bonus), "+750", GOLD)
	}
	if g.saucer.vx == 0 {return}
	x, y := int(g.saucer.x), UFO_Y
	box(x - 10, y + 3, 20, 3, 0xce3864)
	box(x - 6, y - 5, 12, 5, 0x3577ff)
	box(x - 4, y - 7, 8, 6, CYAN)
	box(x - 3, y - 6, 3, 2, WHITE)
	box(x - 11, y - 2, 22, 6, 0xff8829)
	box(x - 13, y - 1, 26, 4, GOLD)
	box(x - 15, y + 1, 30, 2, 0xfff293)
	for i in 0 ..< 5 {box(x - 11 + i * 5, y + 1, 2, 2, (int(g.age * 12) + i) % 3 == 0 ? WHITE : PINK)}
	for i in -1 ..= 1 {box(x - 1 + i * 6, y + 6, 2, 1 + (i + int(g.age * 12)) %% 3, CYAN)}
}

// Paired wing armor, animated exhaust, and a reactor that heats up at half health.
draw_boss :: proc(g: ^Game) {
	b := g.boss
	if b.hp <= 0 {return}
	x, y := int(b.x), int(b.y)
	angry := b.hp * 2 <= b.max_hp
	core := angry ? GOLD : CYAN
	armor := b.flash > 0 ? WHITE : (angry ? 0xff673a : 0xe83986)
	rim := b.flash > 0 ? WHITE : (angry ? 0xffba57 : 0xff9cdb)
	for side in ([2]int{-1, 1}) {
		for i in 0 ..< 3 {
			xx := x + side * (23 + i * 6)
			box(xx - 2, y + 7, 4, 5 + int(3 * math.sin(21 * g.age + f32(i))), 0x883bdf)
			box(xx - 1, y + 7, 2, 5, core)
		}
		for u in 15 ..< 46 {
			xx := x + side * u
			top := y - 9 + min(5, (u - 15) / 3) - max(0, (u - 33) / 2)
			box(xx, top - 2, 1, y + 11 - top, INK)
			box(xx, top, 1, y + 6 - top, 0x543595)
			box(xx, top, 1, 4, armor)
			box(xx, top, 1, 1, rim)
			if u % 7 < 4 {box(xx, y + 2, 1, 2, core)}
		}
		gun := x + side * 35
		box(gun - 4, y + 1, 9, 10, INK)
		box(gun - 3, y + 1, 7, 6, armor)
		box(gun - 2, y + 7, 5, 3, g.next_shot < 0.24 ? WHITE : GOLD)
		box(x + side * 43 - 2, y - 14, 4, 8, armor)
		box(x + side * 43 - 2, y - 15, 4, 2, rim)
	}
	for j in -18 ..= 18 {
		r := min(21, 29 - abs(j))
		box(x - r - 2, y + j, 2 * r + 5, 1, INK)
		box(x - r, y + j, 2 * r + 1, 1, j < 0 ? armor : 0x9b236b)
		if j < -14 || j == 0 {box(x - r, y + j, 2 * r + 1, 1, rim)}
		if abs(j) > 12 {continue}
		d := min(14, 18 - abs(j))
		box(x - d, y + j, 2 * d + 1, 1, INK)
		if abs(j) <= 8 {
			w := min(10, 12 - abs(j))
			box(x - w, y + j, 2 * w + 1, 1, core)
		}
	}
	box(x - 4, y - 6, 9, 13, INK)
	box(x - 4, y - 5, 4, 4, WHITE)
	box(x - 1, y + 13, 3, 5, g.next_shot < 0.24 ? WHITE : core)
	text(113, 37, "MOTHERSHIP", rim)
	box(180, 36, 139, 9, INK)
	box(181, 37, 137, 7, 0x4b2556)
	box(181, 37, 137 * b.hp / b.max_hp, 7, armor)
	box(181, 37, 137 * b.hp / b.max_hp, 2, rim)
}
