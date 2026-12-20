package main

import "core:math"
import rl "vendor:raylib"

Stop :: struct {
	y, color: int,
}

sky_color :: proc(stops: []Stop, y: int) -> rl.Color {
	for i in 1 ..< len(stops) {
		a, b := stops[i - 1], stops[i]
		if y <= b.y {
			c := rgb(a.color)
			for k in 0 ..< 3 {c[k] = u8(int(c[k]) + (int(rgb(b.color)[k]) - int(c[k])) * (y - a.y) / (b.y - a.y))}
			return c
		}
	}
	return rgb(stops[len(stops) - 1].color)
}

planet :: proc(cx, cy, r: int, ring: bool) {
	palette := [7]int{0xffb7ef, 0xe489fc, 0xb264f0, 0x8643db, 0x632db2, 0x42248c, 0x2c1e6e}
	if !ring {palette = {0xfff6c1, 0xffc088, 0xff856a, 0xed4462, 0xba2f68, 0x702270, 0x4c2072}}
	for y in -r ..= r {
		for x in -2 * r ..= 2 * r {
			d := f32(x * x + y * y) / f32(r * r)
			if d <= 1 {
				shade := int(2.2 + 3.6 * f32(x * 4 + y * 3) / f32(r * 4))
				if ring {
					band :=
						int(12 * ((f32(y) + 0.32 * f32(x)) / f32(r) + 0.21 * math.sqrt(1 - d))) %%
						7
					shade = int(2.8 + 2.7 * f32(x * 4 + y * 3) / f32(r * 4))
					if band == 1 || band == 2 || band == 4 {shade += 1}
				} else if (x + 3) * (x + 3) + (y - 3) * (y - 3) < 9 ||
				   (x - 4) * (x - 4) + (y + 4) * (y + 4) < 4 {shade += 1}
				if d > 0.865 {shade = x + y < 0 ? 0 : 4}
				box(cx + x, cy + y, 1, 1, palette[clamp(shade, 0, 6)])
			}
			a := f32(y) + 0.36 * f32(x)
			if !ring || a < 0 && d <= 1 {continue}
			dist := math.sqrt(f32(x * x) + 25 * a * a) / f32(r)
			if 1.16 < dist && dist < 1.85 || 1.98 < dist && dist < 2.08 {
				c := dist < 1.48 ? 0xffcaf3 : (dist < 1.72 ? 0xf880d7 : 0xba58ce)
				if a < 0 && x > 0 {c = 0x8936bd}
				box(cx + x, cy + y, 1, 1, c)
			}
		}
	}
}

// Roughen a ridge between hand-placed peaks, then light the slopes facing the valley.
mountains :: proc(seed: ^u32, peaks: [][2]int, colors: [4]int, edge: int) {
	heights: [WIDTH]int
	for i in 1 ..< len(peaks) {
		a, b := peaks[i - 1], peaks[i]
		for x in a.x ..< b.x {
			jitter := math.sin(f32(x) * 0.39) + random(seed) * 1.8 - 0.9
			y := a.y + (x - a.x) * (b.y - a.y) / (b.x - a.x) + int(1.7 * jitter)
			heights[x] = y
			if y < HEIGHT {box(x, y, 1, HEIGHT - y, colors[0])}
		}
	}
	for y, x in heights {
		side := x < WIDTH / 2 ? 1 : -1
		lit := heights[x + 3 * side] > y
		h := 1 + int(random(seed) * f32(edge))
		if lit {
			box(x, y, 1, h, colors[2])
			box(x, y, 1, 1, colors[3])
		}
		if random(seed) < (lit ? 0.25 : 0.7) {
			for j in 0 ..< h {box(x - side * j / 2, y + j, 1, 1, lit ? colors[2] : colors[1])}
		}
		if random(seed) < 0.25 {box(x, y + edge + h, 2, 1, colors[1])}
	}
}

valley :: proc(s: ^u32) {
	mountains(
		s,
		{
			{0, 166},
			{78, 178},
			{90, 175},
			{116, 190},
			{145, 180},
			{181, 197},
			{188, 195},
			{210, 206},
			{240, 199},
			{258, 191},
			{271, 194},
			{285, 186},
			{300, 190},
			{351, 169},
			{432, 150},
		},
		{0xab3593, 0x932c97, 0xe45393, 0xfc7792},
		5,
	)
	mountains(
		s,
		{
			{0, 140},
			{33, 167},
			{68, 153},
			{102, 188},
			{114, 185},
			{137, 199},
			{158, 193},
			{169, 200},
			{210, 211},
			{243, 207},
			{296, 190},
			{313, 177},
			{321, 181},
			{361, 147},
			{379, 158},
			{432, 129},
		},
		{0x5a2082, 0x49217b, 0x9e369d, 0xea59ae},
		8,
	)
	water := []Stop{{210, 0xffbb66}, {214, 0xff537b}, {224, 0xb13291}, {245, 0x411761}}
	for y in 210 ..< 250 {
		rl.DrawRectangle(0, i32(y), WIDTH, 1, sky_color(water, y))
		for _ in 0 ..< 6 {rl.DrawRectangle(112 + i32(random(s) * 208), i32(y), i32(random(s) * 27) + 2, 1, sky_color(water, max(210, y - 4)))}
	}
	mountains(
		s,
		{
			{0, 132},
			{15, 148},
			{32, 139},
			{47, 171},
			{66, 169},
			{82, 184},
			{97, 182},
			{114, 200},
			{145, 209},
			{163, 212},
			{181, 222},
			{197, 223},
			{213, 239},
			{231, 227},
			{264, 219},
			{284, 209},
			{298, 212},
			{312, 197},
			{324, 200},
			{351, 165},
			{362, 178},
			{383, 162},
			{391, 146},
			{402, 151},
			{432, 119},
		},
		{0x281361, 0x1d1152, 0x63228b, 0xbb3caa},
		13,
	)
	mountains(
		s,
		{
			{0, 151},
			{18, 176},
			{32, 169},
			{55, 196},
			{70, 194},
			{81, 212},
			{100, 207},
			{123, 224},
			{155, 221},
			{181, 235},
			{222, 247},
			{252, 238},
			{296, 226},
			{302, 218},
			{321, 221},
			{340, 201},
			{363, 194},
			{376, 184},
			{383, 191},
			{413, 152},
			{432, 169},
		},
		{0x120c37, 0x0d092c, 0x2f1760, 0x692698},
		10,
	)
	mountains(
		s,
		{
			{0, 189},
			{20, 203},
			{45, 201},
			{58, 222},
			{90, 219},
			{114, 235},
			{152, 234},
			{210, 256},
			{280, 242},
			{344, 223},
			{360, 226},
			{386, 198},
			{411, 192},
			{432, 161},
		},
		{0x080822, 0x07071e, 0x1e1049, 0x482171},
		5,
	)
}

make_sky :: proc(menu: bool) -> rl.RenderTexture2D {
	target := rl.LoadRenderTexture(WIDTH, HEIGHT)
	rl.BeginTextureMode(target)
	defer rl.EndTextureMode()
	s: u32 = 125
	stops := []Stop {
		{0, 0x0b0830},
		{45, 0x181045},
		{104, 0x281362},
		{140, 0x452192},
		{165, 0x872fa8},
		{184, 0xe34c9d},
		{201, 0xff9066},
		{213, 0xffdb79},
	}
	if !menu {stops = {{0, 0x080723}, {70, 0x100d30}, {142, 0x150d3a}, {191, 0x241150}, {229, 0x3c176b}, {248, 0x642580}, {269, 0x942d81}}}
	for y in 0 ..< HEIGHT {rl.DrawRectangle(0, i32(y), WIDTH, 1, sky_color(stops, y))}
	if !menu {planet(386, 184, 19, true); box(0, 0, WIDTH, HEIGHT, 0x180f3e, 166)}
	for i in 0 ..< 440 {
		x, y := int(random(&s) * WIDTH), int(random(&s) * (menu ? 188 : 248))
		colors := [4]int{0x9886ed, 0x7dcafa, 0xefe2ff, 0xf06fbe}
		box(x, y, i % 23 == 0 ? 2 : 1, 1, colors[i % 4], u8(38 + random(&s) * (menu ? 165 : 92)))
	}
	if menu {
		planet(379, 41, 21, true)
		planet(45, 49, 11, false)
		for trail in ([][3]int{{83, 31, 20}, {327, 41, 10}, {413, 108, 17}, {25, 122, 10}, {104, 132, 14}}) {
			for i in 0 ..< trail.z {box(trail.x + i, trail.y - i / 2, 1, 1, 0xbfa4ff, u8(255 - i * 255 / trail.z))}
			box(trail.x - 1, trail.y, 3, 1, 0xffd7fd)
		}
		for _ in 0 ..< 52 {
			y := 153 + i32(random(&s) * 56)
			rl.DrawRectangle(
				i32(random(&s) * WIDTH),
				y,
				5 + i32(random(&s) * 53),
				1,
				sky_color(stops, int(y) + 6),
			)
		}
		valley(&s)
		draw_logo()
	} else {
		mountains(
			&s,
			{
				{0, 200},
				{38, 223},
				{56, 216},
				{89, 232},
				{110, 229},
				{164, 247},
				{193, 239},
				{252, 244},
				{309, 223},
				{336, 233},
				{393, 211},
				{411, 214},
				{432, 198},
			},
			{0x291256, 0x261049, 0x451a74, 0x68278c},
			7,
		)
		mountains(
			&s,
			{
				{0, 222},
				{34, 219},
				{60, 238},
				{79, 236},
				{119, 253},
				{174, 256},
				{190, 249},
				{238, 269},
				{276, 251},
				{298, 258},
				{350, 236},
				{361, 238},
				{400, 221},
				{432, 225},
			},
			{0x160e3a, 0x130d36, 0x2c135a, 0x522072},
			9,
		)
		mountains(
			&s,
			{
				{0, 229},
				{50, 251},
				{73, 246},
				{127, 264},
				{202, 274},
				{322, 263},
				{361, 254},
				{432, 228},
			},
			{0x0a0825, 0x080621, 0x1d0d41, 0x351358},
			6,
		)
	}
	return target
}
