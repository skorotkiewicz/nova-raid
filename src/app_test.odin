#+test
package main

import "core:testing"

tick :: 1.0 / 60

@(test)
movement_and_pause :: proc(t: ^testing.T) {
	g: Game
	update(&g, {start = true}, tick)
	testing.expect(t, g.mode == .Playing && g.lives == 3 && g.remaining == COUNT)
	for _ in 0 ..< 75 {update(&g, {move = -1}, tick)}
	testing.expect_value(t, g.x, 13)
	update(&g, {pause = true}, tick)
	before := g
	update(&g, {fire = true, move = 1}, tick)
	testing.expect(t, g == before)
	update(&g, {back = true}, tick)
	testing.expect(t, g.mode == .Title)
}

@(test)
wave_clear :: proc(t: ^testing.T) {
	g: Game
	update(&g, {start = true}, tick)
	g.alive = {}
	g.alive[0] = true
	g.remaining = 1
	x, y := alien_pos(&g, 0)
	spawn(g.bolts[:], x, y + 5, 0, -305)
	update(&g, {}, tick)
	testing.expect(t, g.mode == .Cleared && g.score == 600 && g.best == 600)
	for _ in 0 ..< 95 {update(&g, {}, tick)}
	testing.expect(t, g.mode == .Playing && g.wave == 2 && g.remaining == COUNT)
	testing.expect_value(t, g.score, 600)
}

@(test)
collect_and_fire :: proc(t: ^testing.T) {
	g: Game
	update(&g, {start = true}, tick)
	spawn(g.drops[:], g.x, SHIP_Y, 0, 66)
	update(&g, {}, tick)
	testing.expect(t, g.power > 0 && !g.drops[0].active && g.score == 100)
	update(&g, {fire = true}, tick)
	testing.expect(t, g.bolts[2].active && !g.bolts[3].active)
	testing.expect(t, g.bolts[1].vx < 0 && g.bolts[2].vx > 0)
}

@(test)
damage_and_restart :: proc(t: ^testing.T) {
	g: Game
	update(&g, {start = true}, tick)
	g.shield = 0
	g.score = 125
	for _ in 0 ..< 2 {spawn(g.bolts[:], g.x, SHIP_Y, 0, 80)}
	update(&g, {}, tick)
	testing.expect(t, g.shield > 0 && g.lives == 2)
	g.top = SHIP_Y - 16 - (ROWS - 1) * 26
	update(&g, {}, tick)
	testing.expect(t, g.mode == .Over)
	for _ in 0 ..< 30 {update(&g, {}, tick)}
	update(&g, {start = true}, tick)
	testing.expect(t, g.lives == 3 && g.best == 125 && g.score == 0 && g.wave == 1)
}

@(test)
bunker_damage :: proc(t: ^testing.T) {
	g := Game {
		lives = 3,
	}
	new_wave(&g)
	for side in ([2]int{-1, 1}) {
		i := side + 1
		x := f32(bunker_left(i) + 9)
		face := side > 0 ? 0 : BUNKER_H - 1
		testing.expect(t, g.bunkers[i][face][9] && g.bunkers[i][face][28])
		y := f32(BUNKER_Y + (side > 0 ? -1 : BUNKER_H))
		spawn(g.bolts[:], x, y, 0, f32(side * 300))
		move_bolts(&g, tick)
		testing.expect(t, !g.bolts[0].active)
		testing.expect(t, !g.bunkers[i][face][9] && g.bunkers[i][face][28])
	}
	// Single thin pixel must still collide between frames.
	g.bunkers[0] = {}
	g.bunkers[0][7][10] = true
	x := f32(bunker_left(0) + 10)
	testing.expect(t, erode(&g, {x = x, y = BUNKER_Y + 11, vy = 300}, x, BUNKER_Y + 3))
	testing.expect(t, !g.bunkers[0][7][10])
	new_wave(&g)
	testing.expect(t, g.bunkers[0][7][10])
}

@(test)
bonus_saucer :: proc(t: ^testing.T) {
	g := Game {
		lives = 3,
	}
	new_wave(&g)
	g.saucer.delay = tick
	advance_saucer(&g, tick)
	testing.expect(t, .Flyby in g.cues && g.saucer.vx != 0)
	g.saucer.x = 100
	spawn(g.bolts[:], 100, UFO_Y + 4, 0, -300)
	update(&g, {}, tick)
	testing.expect(t, g.score == 750 && g.saucer.vx == 0 && g.remaining == COUNT)
	testing.expect(t, !hit_special(&g, 100, UFO_Y))
}

@(test)
formation_and_boss_cycle :: proc(t: ^testing.T) {
	g := Game {
		lives = 3,
		x     = WIDTH / 2,
	}
	for shape in Formation {
		new_wave(&g)
		testing.expect(t, shape == g.formation && g.remaining == COUNT)
		for i in 0 ..< COUNT {
			x, y := alien_pos(&g, i)
			testing.expect(t, x >= 10 && x <= WIDTH - 10 && y > UFO_Y + 12 && y < BUNKER_Y - 8)
		}
	}
	new_wave(&g)
	update(&g, {}, tick)
	testing.expect(t, g.mode == .Playing && g.wave == 5 && g.boss.hp == 24 && g.remaining == 0)
	g.next_shot = 0
	update(&g, {}, tick)
	testing.expect(t, g.bolts[4].active && g.boss.volley == 1)
	for _ in 0 ..< 12 {spawn(g.bolts[:], g.boss.x, g.boss.y, 0, -305)}
	update(&g, {}, tick)
	testing.expect(t, g.boss.hp == 12 && g.drops[0].active)
	for _ in 0 ..< 12 {spawn(g.bolts[:], g.boss.x, g.boss.y, 0, -305)}
	update(&g, {}, tick)
	testing.expect(t, g.mode == .Cleared && g.score == 3100)
	for _ in 0 ..< 95 {update(&g, {}, tick)}
	testing.expect(
		t,
		g.wave == 6 && g.formation == .Grid && g.remaining == COUNT && g.boss.hp == 0,
	)
}

@(test)
score_board :: proc(t: ^testing.T) {
	board := parse_scores("50 4\nbad\n\n-5 1\n30 1\n50 7\n")
	testing.expect(
		t,
		board[0] == Record{50, 7} &&
		board[1] == Record{50, 4} &&
		board[2] == Record{30, 1} &&
		board[3].score == 0,
	)
	for i in 1 ..= 12 {rank_score(&board, {i * 100, 1})}
	testing.expect(t, board[9].score == 300 && board[0].score == 1200)
	testing.expect(t, !rank_score(&board, {100, 1}))
}

@(test)
chiptune_tempo :: proc(t: ^testing.T) {
	slow, fast: Sequencer
	track: [MUSIC_RATE]i16
	compose(&slow, track[:], false, 108)
	testing.expect(t, slow.step == 3 && track[80] != 0)
	compose(&fast, track[:], true, 168)
	testing.expect(t, fast.step == 5 && track[80] != 0)
}
