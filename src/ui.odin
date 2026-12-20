package main

import "core:fmt"
import "core:math"
import rl "vendor:raylib"

// 5x7 arcade lettering, stored top-to-bottom as five-bit rows.
glyphs := [128][7]u8 {
	'A' = {14, 17, 17, 31, 17, 17, 17},
	'B' = {30, 17, 17, 30, 17, 17, 30},
	'C' = {15, 16, 16, 16, 16, 16, 15},
	'D' = {30, 17, 17, 17, 17, 17, 30},
	'E' = {31, 16, 16, 30, 16, 16, 31},
	'F' = {31, 16, 16, 30, 16, 16, 16},
	'G' = {15, 16, 16, 23, 17, 17, 15},
	'H' = {17, 17, 17, 31, 17, 17, 17},
	'I' = {31, 4, 4, 4, 4, 4, 31},
	'J' = {7, 2, 2, 2, 2, 18, 12},
	'K' = {17, 18, 20, 24, 20, 18, 17},
	'L' = {16, 16, 16, 16, 16, 16, 31},
	'M' = {17, 27, 21, 21, 17, 17, 17},
	'N' = {17, 25, 25, 21, 19, 19, 17},
	'O' = {14, 17, 17, 17, 17, 17, 14},
	'P' = {30, 17, 17, 30, 16, 16, 16},
	'Q' = {14, 17, 17, 17, 21, 18, 13},
	'R' = {30, 17, 17, 30, 20, 18, 17},
	'S' = {15, 16, 16, 14, 1, 1, 30},
	'T' = {31, 4, 4, 4, 4, 4, 4},
	'U' = {17, 17, 17, 17, 17, 17, 14},
	'V' = {17, 17, 17, 17, 17, 10, 4},
	'W' = {17, 17, 17, 21, 21, 21, 10},
	'X' = {17, 17, 10, 4, 10, 17, 17},
	'Y' = {17, 17, 17, 10, 4, 4, 4},
	'Z' = {31, 1, 2, 4, 8, 16, 31},
	'0' = {14, 17, 19, 21, 25, 17, 14},
	'1' = {4, 12, 4, 4, 4, 4, 14},
	'2' = {30, 1, 1, 14, 16, 16, 31},
	'3' = {30, 1, 1, 14, 1, 1, 30},
	'4' = {18, 18, 18, 31, 2, 2, 2},
	'5' = {31, 16, 16, 30, 1, 1, 30},
	'6' = {14, 16, 16, 30, 17, 17, 14},
	'7' = {31, 1, 2, 4, 8, 8, 8},
	'8' = {14, 17, 17, 14, 17, 17, 14},
	'9' = {14, 17, 17, 15, 1, 1, 14},
	'<' = {0, 4, 8, 31, 8, 4, 0},
	'+' = {0, 4, 4, 31, 4, 4, 0},
	'>' = {0, 4, 2, 31, 2, 4, 0},
}

text :: proc(x, y: int, msg: string, color: int, size := 1) {
	for ch, i in msg {
		for bits, row in glyphs[ch] {
			for col in 0 ..< 5 {
				if bits & (16 >> uint(col)) !=
				   0 {box(x + (i * 6 + col) * size, y + row * size, size, size, color)}
			}
		}
	}
}

center :: proc(y: int, msg: string, c: int, size := 1) {
	text((WIDTH - (len(msg) * 6 - 1) * size) / 2, y, msg, c, size)
}

sparkle :: proc(x, y, r, c: int) {
	box(x - r, y, r * 2 + 1, 1, c)
	box(x, y - r - 1, 1, r * 2 + 3, c)
	if r > 2 {box(x - 1, y - 1, 3, 3, c)}
	box(x, y, 1, 1, WHITE)
}

ship :: proc(atlas: rl.Texture2D, x, y, scale: int, t: f32) {
	flame := 5 + int(t * 30) % 4
	box(x - 2 * scale, y + 7 * scale, 5 * scale, (flame - 2) * scale, 0x2764f6)
	box(x - scale, y + 7 * scale, 3 * scale, flame * scale, CYAN)
	box(x, y + 7 * scale, scale, scale * (flame - 2), WHITE)
	stamp(atlas, SHIP, x, y, 0, scale)
}

keycap :: proc(x: int, key: string) {
	w := 8 + 6 * len(key)
	box(x, 249, w, 14, 0x695698)
	box(x, 248, w, 13, LILAC)
	box(x + 1, 249, w - 2, 11, 0x241651)
	text(x + 4, 251, key, WHITE)
}

button :: proc(y: int, msg: string, hover: bool, t: f32) {
	x :: WIDTH / 2 - 84
	v := y - (hover ? 1 : 0)
	box(x - 3, v, 174, 32, INK)
	box(x, v - 3, 168, 38, INK)
	box(x, v + 2, 168, 28, 0xca451e)
	box(x + 2, v + 2, 164, 30, 0xbc391e)
	box(x, v + 2, 168, 23, 0xff9324)
	box(x + 2, v, 164, 27, 0xff9a22)
	box(x + 2, v + 2, 164, 22, hover ? 0xffeb68 : GOLD)
	box(x + 3, v, 162, 3, 0xfff9ac)
	box(x + 2, v + 3, 2, 19, 0xffef79)
	box(x + 164, v + 3, 2, 19, 0xffef79)
	center(v + 7, msg, 0x331036, 2)
	for side in ([2]int{-1, 1}) {
		for i in 0 ..< 5 {
			u := WIDTH / 2 + side * (75 - i - int(1.5 * math.sin(5 * t)))
			box(u, v + 10 + i, 1, 9 - i * 2, 0x5d1a42)
		}
	}
}

menu :: proc(atlas: rl.Texture2D, t: f32, hover, muted: bool) {
	for p, i in ([][2]int{{19, 74}, {66, 65}, {113, 14}, {122, 42}, {156, 118}, {293, 14}, {313, 39}, {366, 104}, {403, 81}, {89, 143}, {322, 146}, {41, 17}, {258, 126}}) {
		sparkle(
			p.x,
			p.y,
			2 + int(1.7 * math.sin(3 * t + f32(i) * 2)),
			i % 2 == 0 ? 0xffebaa : 0xffedff,
		)
	}
	for kind, i in ([3]int{2, 0, 1}) {
		y := (i == 1 ? 28 : 35) + int(2.2 * math.sin(3 * t + f32(i) * 2))
		stamp(atlas, kind, 156 + i * 60, y, (int(t * 3) + i) % 2, 2)
	}
	button(141, "PRESS SPACE", hover, t)
	ship(atlas, WIDTH / 2, 204 + int(2 * math.sin(t * 4)), 2, t)
	box(0, 240, WIDTH, 30, 0x0b0724)
	box(0, 240, WIDTH, 1, 0x503783)
	keycap(21, "<"); keycap(38, ">"); text(58, 251, "MOVE", LILAC)
	keycap(103, "SPACE"); text(147, 251, "FIRE", LILAC)
	keycap(193, "P"); text(213, 251, "PAUSE", LILAC)
	keycap(265, "M"); text(285, 251, muted ? "MUTED" : "SOUND", muted ? PINK : LILAC)
	keycap(337, "H"); text(357, 251, "SCORES", LILAC)
}

playfield :: proc(g: ^Game, atlas: rl.Texture2D, hover, muted: bool, t: f32) {
	draw_bunkers(g)
	draw_saucer(g)
	draw_boss(g)
	for alive, i in g.alive {
		if !alive {continue}
		x, y := alien_pos(g, i)
		stamp(atlas, i / COLS, int(x), int(y), (int(g.age * 3) + i / COLS) % 2)
	}
	for b in g.bolts {
		if !b.active {continue}
		x, y := int(b.x), int(b.y)
		c := b.vy < 0 ? CYAN : PINK
		box(x - 3, y - 6, 7, 13, c, 45)
		box(x - 1, y - 4, 3, 9, c)
		box(x, y - 3, 1, 7, WHITE)
	}
	for b in g.drops {
		if b.active {stamp(atlas, TOKEN, int(b.x), int(b.y))}
	}
	for p in g.particles {
		if p.life > 0 {
			box(
				int(p.x),
				int(p.y),
				2,
				2,
				p.life > 0.3 ? WHITE : sprites[p.kind].colors[0],
				u8(min(255, p.life * 1600)),
			)
		}
	}
	if g.lives > 0 {
		if g.shield > 0 {
			glow := u8(130 + 100 * math.sin(20 * g.age))
			for side in ([2]int{-1, 1}) {
				box(int(g.x) + side * 14, SHIP_Y - 4, 1, 9, CYAN, glow)
				for sign in ([2]int{-1, 1}) {
					for i in 0 ..< 4 {
						box(int(g.x) + side * (13 - i), SHIP_Y + sign * (5 + i), 1, 1, CYAN, glow)
					}
				}
			}
		}
		ship(atlas, int(g.x), SHIP_Y, 1, g.age)
	}
	if g.power > 0 {
		box(int(g.x) - 11, SHIP_Y + 18, 23, 2, INK)
		box(int(g.x) - 11, SHIP_Y + 18, int(23 * g.power / 6), 2, GOLD)
	}
	box(0, 0, WIDTH, 29, 0x090621)
	box(0, 28, WIDTH, 1, 0x493078)
	text(12, 11, "SCORE", CYAN); text(49, 11, fmt.tprintf("%06d", g.score), WHITE)
	text(104, 11, "BEST", PINK); text(135, 11, fmt.tprintf("%06d", g.best), WHITE)
	text(195, 11, fmt.tprintf("WAVE %02d", g.wave), GOLD)
	if muted {text(262, 11, "MUTED", LILAC)} else {text(255, 11, "P PAUSE", LILAC)}
	text(307, 11, "LIVES", CYAN)
	for i in 0 ..< g.lives {stamp(atlas, SHIP, 352 + 27 * i, 14)}
	if g.mode == .Playing {return}
	box(0, 29, WIDTH, HEIGHT - 29, 0x080422, 173)
	if g.mode == .Cleared {
		center(113, boss_wave(g.wave) ? "BOSS DOWN" : "WAVE CLEAR", GOLD, 3)
		center(148, "500 BONUS", WHITE, 2)
		return
	}
	paused := g.mode == .Paused
	center(80, paused ? "PAUSED" : "GAME OVER", paused ? CYAN : PINK, 3)
	center(116, fmt.tprintf("SCORE %06d", g.score), WHITE, 2)
	button(151, paused ? "RESUME" : "PLAY AGAIN", hover, t)
	center(201, "ESC TO TITLE", LILAC)
}
