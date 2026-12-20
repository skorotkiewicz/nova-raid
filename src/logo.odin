package main

// NOVA RAID, one bit per pixel of each horizontal stroke.
logo := [8][11]int {
	{455, 455, 487, 487, 503, 511, 479, 463, 463, 455, 455}, // N
	{124, 254, 511, 455, 455, 455, 455, 455, 511, 254, 124}, // O
	{903, 903, 903, 903, 903, 903, 462, 462, 252, 252, 120}, // V
	{124, 254, 511, 455, 455, 511, 511, 511, 455, 455, 455}, // A
	{510, 511, 511, 455, 455, 511, 510, 508, 478, 463, 455}, // R
	{124, 254, 511, 455, 455, 511, 511, 511, 455, 455, 455}, // A
	{7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7}, // I
	{508, 510, 511, 455, 455, 455, 455, 455, 511, 510, 508}, // D
}

// Layer the outline, extrusion, banded face, then beveled edges.
draw_logo :: proc() {
	widths := [8]int{9, 9, 10, 9, 9, 9, 3, 9}
	mask: [44][WIDTH]bool
	x := 65
	for letter, i in logo {
		if i == 4 {x += 12}
		for bits, j in letter {
			for k in 0 ..< widths[i] {
				if bits & (1 << uint(widths[i] - 1 - k)) == 0 {continue}
				for v in j * 4 ..< j * 4 + 4 {
					for u in 0 ..< 4 {mask[v][x + 4 * k + u - v / 5] = true}
				}
			}
		}
		x += widths[i] * 4 + 5
	}
	for layer in 0 ..< 5 {
		for line, y in mask {
			for on, u in line {
				if !on {continue}
				v := 66 + y
				switch layer {
				case 0:
					box(u - 6, v - 4, 10, 20, 0x0d062b)
				case 1:
					box(u - 3, v + 4, 4, 7, 0x722197)
				case 2:
					box(u - 2, v, 4, 7, 0xbc2379)
				case 3:
					box(u - 2, v - 1, 5, 5, 0x420f54)
				case 4:
					colors := [11]int {
						0xfffdd8,
						0xfff59f,
						0xffdc60,
						0xffbf37,
						0xff9c26,
						0xfa5a30,
						0xff7346,
						0xff5057,
						0xff3964,
						0xff2466,
						0xff2466,
					}
					c := colors[y / 4]
					if !line[u - 2] {c = 0xffe799}
					if y < 2 || !mask[y - 2][u] {c = 0xfffef2}
					if !line[u + 2] {c = 0xdc275e}
					if y >= 42 || !mask[y + 2][u] {c = 0xf58aaa}
					box(u, v, 1, 1, c)
				}
			}
		}
	}
}
