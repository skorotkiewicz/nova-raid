package main

import "core:math"

WIDTH :: 432
HEIGHT :: 270
SHIP_Y :: 244
COLS :: 9
ROWS :: 4
COUNT :: COLS * ROWS

Mode :: enum {
	Title,
	Playing,
	Paused,
	Cleared,
	Over,
}
Cue :: enum {
	Fire,
	Burst,
	Hit,
	Power,
	Launch,
	Clear,
	Lose,
	Chip,
	Flyby,
}
Input :: struct {
	move:                     f32,
	fire, start, pause, back: bool,
}

Bolt :: struct {
	x, y, vx, vy: f32,
	active:       bool,
}

Particle :: struct {
	x, y, vx, vy, life: f32,
	kind:               int,
}

Game :: struct {
	mode:                            Mode,
	formation:                       Formation,
	bunkers:                         [4]Bunker,
	saucer:                          Saucer,
	ufo_bonus, bonus_x:              f32,
	boss:                            Mothership,
	wave, lives, score, best:        int,
	age, wait:                       f32,
	x, cooldown, shield, power:      f32,
	// The surviving fleet moves as a single unit.
	left, top, direction, next_shot: f32,
	alive:                           [COUNT]bool,
	remaining:                       int,
	bolts:                           [64]Bolt,
	drops:                           [6]Bolt,
	particles:                       [192]Particle,
	particle_index:                  int,
	seed:                            u32,
	cues:                            bit_set[Cue],
}

random :: proc(seed: ^u32) -> f32 {
	seed^ = seed^ * 1664525 + 1013904223
	return f32(seed^ >> 8) / 16777216
}

new_wave :: proc(g: ^Game) {
	g.mode = .Playing
	g.wave += 1
	g.left = WIDTH / 2 - (COLS - 1) * 18
	g.top = 63
	g.direction = 1
	g.next_shot = 1.15
	g.remaining = COUNT
	g.shield = 1
	g.cooldown = 0
	g.bolts = {}
	g.drops = {}
	g.formation = Formation((g.wave - 1) % 5 % 4)
	g.boss = {}
	g.saucer = {
		delay = 5.0,
	}
	g.ufo_bonus = 0
	for &cover in g.bunkers {repair(&cover)}
	if boss_wave(g.wave) {
		hp := 24 + min(36, (g.wave / 5 - 1) * 6)
		g.boss = {
			x      = WIDTH / 2,
			y      = 87,
			hp     = hp,
			max_hp = hp,
		}
		g.alive = {}
		g.remaining = 0
	} else {
		for &v in g.alive {v = true}
	}
	g.cues += {.Launch}
}

alien_pos :: proc(g: ^Game, i: int) -> (x, y: f32) {
	x = g.left + f32(i % COLS) * 36
	y =
		g.top +
		formation_offset(g.formation, i % COLS) +
		f32(i / COLS) * 26 +
		2 * math.sin(4 * g.age + f32(i % COLS) * 0.6)
	return
}

burst :: proc(g: ^Game, x, y: f32, kind: int) {
	for _ in 0 ..< 18 {
		g.particles[g.particle_index] = {
			x,
			y,
			random(&g.seed) * 128 - 64,
			random(&g.seed) * 128 - 80,
			0.12 + random(&g.seed) * 0.32,
			kind,
		}
		g.particle_index = (g.particle_index + 1) % len(g.particles)
	}
}

spawn :: proc(pool: []Bolt, x, y, vx, vy: f32) {
	for &b in pool {
		if !b.active {
			b = {x, y, vx, vy, true}
			return
		}
	}
}

advance_fleet :: proc(g: ^Game, dt: f32) {
	level := f32(min(g.wave - 1, 12))
	speed := 23 + level * 4 + 56 * (1 - f32(g.remaining) / COUNT)
	g.left += dt * g.direction * speed
	// Only the lowest alien in each occupied column can shoot.
	shooters: [COLS]int
	n := 0
	turn := false
	for col in 0 ..< COLS {
		for row := ROWS - 1; row >= 0; row -= 1 {
			i := row * COLS + col
			if !g.alive[i] {continue}
			shooters[n] = i
			n += 1
			x, y := alien_pos(g, i)
			if (x < 18 && g.direction < 0) || (x > WIDTH - 18 && g.direction > 0) {turn = true}
			if y >= SHIP_Y - 16 {g.lives = 0}
			break
		}
	}
	if turn {
		g.direction = -g.direction
		g.top += 9
	}
	g.next_shot -= dt
	if g.next_shot <= 0 && n > 0 {
		i := shooters[int(random(&g.seed) * f32(n))]
		x, y := alien_pos(g, i)
		vy := 83 + level * 6
		vx := clamp((g.x - x) * vy / max(30, SHIP_Y - y), -44, 44)
		spawn(g.bolts[:], x, y + 8, vx, vy)
		g.next_shot = (0.66 + random(&g.seed) * 0.36) / (1 + 0.12 * level)
	}
}

move_bolts :: proc(g: ^Game, dt: f32) {
	for &b in g.bolts {
		if !b.active {continue}
		old_x, old_y := b.x, b.y
		b.x += b.vx * dt
		b.y += b.vy * dt
		if b.y < 26 || b.y > HEIGHT || b.x < 0 || b.x > WIDTH {
			b.active = false
			continue
		}
		if erode(g, b, old_x, old_y) {b.active = false; continue}
		if b.vy > 0 {
			if g.shield <= 0 && abs(b.x - g.x) < 9 && abs(b.y - SHIP_Y) < 8 {
				b.active = false
				g.lives -= 1
				g.shield = 1.6
				g.cues += {.Hit}
				burst(g, g.x, SHIP_Y, 4)
			}
			continue
		}
		if hit_special(g, b.x, b.y) {b.active = false; continue}
		for &alive, i in g.alive {
			if !alive {continue}
			x, y := alien_pos(g, i)
			if abs(b.x - x) < 10 && abs(b.y - y) < 10 {
				b.active = false
				alive = false
				g.remaining -= 1
				g.score += (ROWS - i / COLS) * 25
				burst(g, x, y, i / COLS)
				g.cues += {.Burst}
				if (COUNT - g.remaining) % 7 == 4 {spawn(g.drops[:], x, y, 0, 66)}
				break
			}
		}
	}
	for &b in g.drops {
		if !b.active {continue}
		b.y += dt * b.vy
		if abs(b.x - g.x) < 17 && abs(b.y - SHIP_Y) < 13 {
			b.active = false
			g.power = 6
			g.cues += {.Power}
			g.score += 100
			burst(g, g.x, SHIP_Y, 1)
		} else if b.y > HEIGHT {b.active = false}
	}
}

update :: proc(g: ^Game, input: Input, dt: f32) {
	g.cues = {}
	if input.back && (g.mode == .Paused || g.mode == .Over) {
		g.mode = .Title
		return
	}
	switch g.mode {
	case .Title, .Over:
		g.wait = max(0, g.wait - dt)
		if input.start && g.wait <= 0 {
			g^ = Game {
				lives = 3,
				best  = g.best,
				x     = WIDTH / 2,
				seed  = 421,
			}
			new_wave(g)
		}
		return
	case .Paused:
		if input.pause || input.start {g.mode = .Playing}
		return
	case .Playing:
		if input.pause || input.back {g.mode = .Paused; return}
	case .Cleared:
		g.wait -= dt
		if g.wait <= 0 {new_wave(g)}
	}
	g.age += dt
	for &p in g.particles {
		if p.life <= 0 {continue}
		p.life -= dt
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.vy += 110 * dt
	}
	if g.mode == .Cleared {return}
	g.x = clamp(g.x + input.move * dt * 188, 13, WIDTH - 13)
	g.cooldown -= dt
	g.shield = max(0, g.shield - dt)
	g.power = max(0, g.power - dt)
	if input.fire && g.cooldown <= 0 {
		spawn(g.bolts[:], g.x, SHIP_Y - 11, 0, -305)
		if g.power > 0 {
			for side in ([2]f32{-1, 1}) {spawn(g.bolts[:], g.x + side * 7, SHIP_Y - 5, side * 52, -305)}
		}
		g.cooldown = 0.145
		g.cues += {.Fire}
	}
	if boss_wave(g.wave) {
		advance_boss(g, dt)
	} else {
		g.ufo_bonus = max(0, g.ufo_bonus - dt)
		advance_saucer(g, dt)
		advance_fleet(g, dt)
	}
	move_bolts(g, dt)
	if g.lives <= 0 {
		g.lives = 0
		g.mode = .Over
		g.wait = 0.45
		g.cues += {.Lose}
	} else if g.remaining == 0 && g.boss.hp == 0 {
		g.mode = .Cleared
		g.wait = 1.5
		g.score += 500
		g.cues += {.Clear}
	}
	g.best = max(g.score, g.best)
}
