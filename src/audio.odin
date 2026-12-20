package main

import rl "vendor:raylib"

// Square-wave sweeps and noise, synthesized once on startup.
make_sound :: proc(cue: Cue) -> rl.Sound {
	rate :: 22050
	samples: [rate]i16
	length := [Cue]int {
		.Fire   = 90,
		.Burst  = 150,
		.Hit    = 270,
		.Power  = 300,
		.Launch = 340,
		.Clear  = 550,
		.Lose   = 750,
		.Chip   = 64,
		.Flyby  = 440,
	}
	count := rate * length[cue] / 1000
	phase: f32
	seed: u32 = 325
	for i in 0 ..< count {
		t := f32(i) / f32(count)
		freq, noise: f32
		switch cue {
		case .Chip:
			freq = 166; noise = 0.8
		case .Flyby:
			freq = 450 + f32(int(t * 12) % 3) * 100
		case .Fire:
			freq = 1100 - 900 * t
		case .Burst:
			freq = 340 - 260 * t; noise = 0.65
		case .Hit:
			freq = 180 - 110 * t; noise = 0.85
		case .Power:
			freq = 440 + 110 * f32(int(t * 7))
		case .Launch:
			notes := [4]f32{262, 392, 523, 784}
			freq = notes[int(t * 4)]
		case .Clear:
			notes := [5]f32{392, 523, 659, 784, 1047}
			freq = notes[int(t * 5)]
		case .Lose:
			notes := [5]f32{392, 330, 294, 220, 147}
			freq = notes[int(t * 5)]
		}
		phase += freq / rate
		if phase >= 1 {phase -= 1}
		wave: f32 = phase < 0.35 ? 1 : -0.55
		samples[i] = i16(3900 * (1 - t) * (wave * (1 - noise) + noise * (random(&seed) * 2 - 1)))
	}
	return rl.LoadSoundFromWave(
		{
			frameCount = u32(count),
			sampleRate = rate,
			sampleSize = 16,
			channels = 1,
			data = &samples,
		},
	)
}
