package main

import rl "vendor:raylib"

INK :: 0x10082c
WHITE :: 0xfffaff
GOLD :: 0xffce42
CYAN :: 0x4af5ff
PINK :: 0xff4987
LILAC :: 0xb9aaf6

rgb :: proc(c: int, alpha: u8 = 255) -> rl.Color {
	return {u8(c >> 16), u8(c >> 8), u8(c), alpha}
}

box :: proc(x, y, w, h, c: int, alpha: u8 = 255) {
	rl.DrawRectangle(i32(x), i32(y), i32(w), i32(h), rgb(c, alpha))
}

// Each row includes the center pixel. Reflect it to make the other half.
Sprite :: struct {
	colors: [5]int,
	rows:   []string,
	step:   [2]string,
}

SHIP :: 4
TOKEN :: 5
sprites := [6]Sprite {
	{
		colors = {0xff4691, 0xffabe8, 0xfff5e7, 0xc82580, 0x722168},
		rows = {
			"..ba......",
			"...ab.....",
			"....a.bbbc",
			"...abccccc",
			"..abbbaaaa",
			".aabaaaaaa",
			".aakkkkkkk",
			".aakkkcckk",
			".daakkcckk",
			".daaakbbkk",
			"..dddaaaaa",
			"..eddddddd",
			"..da.ed..e",
			"..a..a....",
		},
		step = {"...a.b...d", "....a.a..a"},
	},
	{
		colors = {0xff9229, 0xffe357, 0xfffba2, 0xd95332, 0x942551},
		rows = {
			".........b",
			".b......ba",
			".ba...bbcc",
			".ababbcccb",
			"..abbbbaaa",
			".baabaaaaa",
			".abaakaaaa",
			"..aaakkkkk",
			"..daakkcck",
			"..daaakcck",
			"...daaaaab",
			"..adddddee",
			"..b.ed..ea",
			".....a....",
		},
		step = {"....ed...a", "....b....."},
	},
	{
		colors = {0x22e6ed, 0x83ffef, 0xf5fff0, 0x228ee3, 0x4651c3},
		rows = {
			"......b...",
			".....ba...",
			"....bdaaaa",
			"...abbbccc",
			"...abbaaaa",
			".baabaaaaa",
			".bdaakkkkk",
			"..daakkkcc",
			".aaadkkbbc",
			"bd..daakbb",
			"a...eddaaa",
			"....adeeee",
			"...ba..da.",
			"...a....b.",
		},
		step = {".....b..a.", ".....ab.a."},
	},
	{
		colors = {0x70f384, 0xc5ff6b, 0xfefff4, 0x21bd99, 0x167a9a},
		rows = {
			".........b",
			"........aa",
			".........d",
			"....abbbbc",
			"...abcccbb",
			"..abbaaaaa",
			"..aakkkkkk",
			"b.aakkcckk",
			"aaaakkcckk",
			".daaakbbkk",
			"..daaaaaaa",
			"...edddddd",
			"....aa..e.",
			"...bb...a.",
		},
		step = {".....aa.e.", ".....bb.a."},
	},
	{
		colors = {0xeefaff, 0x9cadff, 0xffffff, 0x5962c1, 0x323071},
		rows = {
			"...........c",
			"..........ca",
			"..........ca",
			".........caa",
			".........cat",
			"........catw",
			"....c...catm",
			"....a...camn",
			"....a..caanp",
			"...cabcaaann",
			"...cabcaabbk",
			"..caabaaabka",
			"..caaaabbkrb",
			".caabbddeerb",
			"cabbdrreerre",
			"arrreooeekkk",
			"breeeooeeggo",
			"e....kkk....",
		},
		step = {},
	},
	{
		colors = {0xffc329, 0xfff288, 0xffffff, 0xf78114, 0xe84422},
		rows = {
			"....bbb",
			"...baaa",
			"..bacck",
			".bacckk",
			".baakkc",
			"baakkcc",
			"baakccc",
			"baakkkk",
			".aakkkc",
			".dadkkc",
			"..dadkk",
			"...ddak",
			"....ddd",
		},
		step = {},
	},
}

sprite_color :: proc(pal: [5]int, p: u8) -> int {
	if p >= 'a' && p <= 'e' {return pal[p - 'a']}
	switch p {
	case 't':
		return 0x67fffb
	case 'w':
		return 0xffffff
	case 'm':
		return 0x19c6ff
	case 'n':
		return 0x165ddd
	case 'p':
		return 0x27218d
	case 'r':
		return 0xff4177
	case 'o':
		return 0xff943e
	case 'g':
		return 0x06eafc
	}
	return INK
}

// Two animation frames per sprite, with a one-pixel silhouette for contrast.
make_fleet :: proc() -> rl.Texture2D {
	STRIDE :: 24 * len(sprites)
	pixels: [48][STRIDE]rl.Color
	for s, i in sprites {
		for frame in 0 ..< 2 {
			for pass in 0 ..< 2 {
				for row, j in s.rows {
					line := row
					foot := j - len(s.rows) + 2
					if frame == 1 && foot >= 0 && len(s.step[foot]) > 0 {line = s.step[foot]}
					for k in 0 ..< len(line) {
						if line[k] == '.' {continue}
						y := 12 - len(s.rows) / 2 + j + frame * 24
						if frame == 1 {
							if i == 2 && k <= 2 && j >= 5 || i == 3 && k < 2 {y -= 2}
							if i == 1 && j <= 3 && k < 4 {y += 1}
						}
						for side in ([2]int{-1, 1}) {
							x := 12 + i * 24 + side * (len(line) - 1 - k)
							if pass == 0 {
								for v in y - 1 ..= y + 1 {
									for u in max(i * 24, x - 1) ..= min(i * 24 + 23, x + 1) {pixels[v][u] = rgb(INK)}
								}
							} else {pixels[y][x] = rgb(sprite_color(s.colors, line[k]))}
						}
					}
				}
			}
		}
	}
	return rl.LoadTextureFromImage(
		{
			data = &pixels,
			width = STRIDE,
			height = 48,
			mipmaps = 1,
			format = .UNCOMPRESSED_R8G8B8A8,
		},
	)
}

stamp :: proc(atlas: rl.Texture2D, id, x, y: int, frame := 0, scale := 1) {
	size := 24 * scale
	rl.DrawTexturePro(
		atlas,
		{f32(id * 24), f32(frame * 24), 24, 24},
		{f32(x - size / 2), f32(y - size / 2), f32(size), f32(size)},
		{},
		0,
		rl.WHITE,
	)
}
