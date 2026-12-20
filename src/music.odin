package main

import "core:math"
import rl "vendor:raylib"

MUSIC_RATE :: 22050
MUSIC_BUFFER :: 1024

Sequencer :: struct {
	step:                       int,
	progress, lead, bass, kick: f32,
	noise:                      u32,
}

// One step is an eighth note. Zero is a rest. Both voices share a 4-bar loop.
compose :: proc(seq: ^Sequencer, samples: []i16, boss: bool, tempo: f32) {
	melody := [32]int {
		76,
		0,
		71,
		74,
		76,
		79,
		78,
		74,
		72,
		0,
		67,
		71,
		74,
		72,
		71,
		0,
		67,
		71,
		74,
		79,
		0,
		78,
		76,
		74,
		69,
		72,
		76,
		74,
		71,
		0,
		74,
		71,
	}
	roots := [4]int{40, 36, 43, 38}
	if boss {
		melody = {
			64,
			67,
			71,
			64,
			70,
			0,
			67,
			70,
			65,
			68,
			72,
			65,
			71,
			0,
			68,
			71,
			64,
			67,
			71,
			74,
			76,
			74,
			71,
			67,
			63,
			66,
			69,
			72,
			75,
			72,
			69,
			66,
		}
		roots = {40, 41, 40, 39}
	}
	bass_line := [8]int{0, 12, 0, 7, 0, 12, 7, 12}
	for &sample in samples {
		t := seq.progress
		i := seq.step
		note := melody[i]
		root := roots[i / 8] + bass_line[i % 8]
		seq.lead += 440 * math.pow(f32(2), f32(note - 69) / 12) / MUSIC_RATE
		seq.bass += 440 * math.pow(f32(2), f32(root - 69) / 12) / MUSIC_RATE
		seq.kick += (52 + 145 * (1 - t) * (1 - t)) / MUSIC_RATE
		seq.lead -= math.floor(seq.lead)
		seq.bass -= math.floor(seq.bass)
		seq.kick -= math.floor(seq.kick)
		// Pulse lead, triangle bass, descending drum and noise hats.
		level: f32 = 1250 * (4 * abs(seq.bass - 0.5) - 1)
		if note > 0 {level += 900 * (1 - t) * (seq.lead < 0.25 ? 1 : -0.333)}
		if i % 4 == 0 {level += 1150 * (1 - t) * math.sin(6.283185 * seq.kick)}
		level += (random(&seq.noise) * 2 - 1) * max(0, 1 - t * 6) * (i % 4 == 2 ? 1100 : 410)
		sample = i16(level * min(1, t * 48) * (1 - t))
		seq.progress += tempo / (30 * MUSIC_RATE)
		if seq.progress >= 1 {seq.progress -= 1; seq.step = (i + 1) % 32}
	}
}

stream_music :: proc(stream: rl.AudioStream, seq: ^Sequencer, g: ^Game, muted: bool) {
	if !rl.IsAudioStreamValid(stream) {return}
	if muted || g.mode != .Playing {
		if rl.IsAudioStreamPlaying(stream) {rl.StopAudioStream(stream)}
		return
	}
	if !rl.IsAudioStreamPlaying(stream) {rl.PlayAudioStream(stream)}
	boss := boss_wave(g.wave)
	tempo := 108 + f32(COUNT - g.remaining) * 0.95
	if boss {tempo = g.boss.hp * 2 <= g.boss.max_hp ? 168 : 144}
	for rl.IsAudioStreamProcessed(stream) {
		pcm: [MUSIC_BUFFER]i16
		compose(seq, pcm[:], boss, tempo)
		rl.UpdateAudioStream(stream, &pcm, MUSIC_BUFFER)
	}
}
