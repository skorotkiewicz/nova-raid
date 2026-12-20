package main

import "core:math"

BUNKER_Y :: 199
BUNKER_W :: 38
BUNKER_H :: 16
Bunker :: [BUNKER_H][BUNKER_W]bool

bunker_left :: proc(i: int) -> int {
	return 60 + i * 104 - BUNKER_W / 2
}

repair :: proc(b: ^Bunker) {
	for &row, y in b {
		for &solid, x in row {
			edge := min(x, BUNKER_W - 1 - x)
			solid = edge + y >= 7 && (y < 9 || edge < max(10, 21 - y))
		}
	}
}

// Sweep the shot between frames, including a one-pixel remnant of cover.
erode :: proc(g: ^Game, b: Bolt, old_x, old_y: f32) -> bool {
	if max(old_y, b.y) < BUNKER_Y || min(old_y, b.y) >= BUNKER_Y + BUNKER_H {return false}
	steps := max(1, int(math.ceil(abs(b.y - old_y))))
	for step in 0 ..= steps {
		frac := f32(step) / f32(steps)
		y := int(old_y + (b.y - old_y) * frac) - BUNKER_Y
		if y < 0 || y >= BUNKER_H {continue}
		world_x := int(old_x + (b.x - old_x) * frac)
		for &cover, i in g.bunkers {
			x := world_x - bunker_left(i)
			if x < 0 || x >= BUNKER_W || !cover[y][x] {continue}
			// Offset the crater into the face that was hit.
			cy := y + (b.vy > 0 ? 2 : -2)
			for v in max(0, cy - 4) ..= min(BUNKER_H - 1, cy + 4) {
				for u in max(0, x - 4) ..= min(BUNKER_W - 1, x + 4) {
					if (v - cy) * (v - cy) + (u - x) * (u - x) <= 16 {cover[v][u] = false}
				}
			}
			burst(g, f32(world_x), f32(y + BUNKER_Y), 2)
			g.cues += {.Chip}
			return true
		}
	}
	return false
}

Formation :: enum {
	Grid,
	Spear,
	Wings,
	Zigzag,
}

formation_offset :: proc(shape: Formation, col: int) -> f32 {
	d := abs(col - COLS / 2)
	switch shape {
	case .Grid:
		return 0
	case .Spear:
		return f32(4 - d) * 7
	case .Wings:
		return f32(d) * 7
	case .Zigzag:
		return f32(col % 2) * 18
	}
	return 0
}

UFO_Y :: 39
Saucer :: struct {
	x, vx, delay: f32,
}

advance_saucer :: proc(g: ^Game, dt: f32) {
	s := &g.saucer
	if s.delay > 0 {
		s.delay -= dt
		if s.delay > 0 {return}
		s.vx = random(&g.seed) < 0.5 ? 77 : -77
		s.x = s.vx > 0 ? -16 : WIDTH + 16
		g.cues += {.Flyby}
	}
	s.x += s.vx * dt
	if s.x < -16 || s.x > WIDTH + 16 {s^ = {
			delay = 9 + random(&g.seed) * 5,
		}}
}

Mothership :: struct {
	x, y, age, flash:   f32,
	hp, max_hp, volley: int,
}

boss_wave :: proc(wave: int) -> bool {
	return wave > 0 && wave % 5 == 0
}

advance_boss :: proc(g: ^Game, dt: f32) {
	b := &g.boss
	b.age += dt
	b.flash = max(0, b.flash - dt)
	b.x = WIDTH / 2 + 143 * math.sin(b.age * 0.92)
	b.y = 87 + 18 * math.sin(b.age * 2.1)
	g.next_shot -= dt
	if g.next_shot > 0 {return}
	angry := b.hp * 2 <= b.max_hp
	speed := f32(102 + min(45, g.wave * 2))
	if b.volley % 2 == 0 {
		// Fan from the reactor, with an extra pair in the second phase.
		n := angry ? 3 : 2
		for lane in -n ..= n {spawn(g.bolts[:], b.x, b.y + 16, f32(lane) * 34, speed)}
	} else {
		// Twin wing cannons lead their shots toward the player's lane.
		for side in ([2]f32{-1, 1}) {
			x := b.x + side * 35
			vx := clamp((g.x - x) * speed / (SHIP_Y - b.y - 10), -111, 111)
			spawn(g.bolts[:], x, b.y + 10, vx, speed)
		}
	}
	b.volley += 1
	g.next_shot = angry ? 0.79 : 1.16
}

hit_special :: proc(g: ^Game, x, y: f32) -> bool {
	if g.saucer.vx != 0 && abs(g.saucer.x - x) < 15 && abs(UFO_Y - y) < 8 {
		g.saucer = {
			delay = 12,
		}
		burst(g, x, y, 1)
		g.score += 750
		g.ufo_bonus = 1.1
		g.bonus_x = clamp(x, 22, WIDTH - 22)
		g.cues += {.Power}
		return true
	}
	b := &g.boss
	if b.hp <= 0 ||
	   abs(b.x - x) > 44 ||
	   abs(b.y - y) > (abs(b.x - x) < 21 ? 18 : 10) {return false}
	b.hp -= 1
	b.flash = 0.075
	g.score += 25
	g.cues += {.Burst}
	burst(g, x, y, 0)
	if b.hp == b.max_hp / 2 {spawn(g.drops[:], b.x, b.y, 0, 66)}
	if b.hp == 0 {
		g.score += 2000
		for i in -4 ..= 4 {burst(g, b.x + f32(i * 10), b.y, abs(i) % 4)}
	}
	return true
}
