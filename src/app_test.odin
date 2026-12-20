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
