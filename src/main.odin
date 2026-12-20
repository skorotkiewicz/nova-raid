package main

import rl "vendor:raylib"

WEB :: ODIN_OS == .Freestanding

// Both the desktop loop and the browser callback own one session across frames.
Session :: struct {
	game:                            Game,
	board:                           Board,
	show_scores, quit, audio, muted: bool,
	t:                               f32,
	atlas:                           rl.Texture2D,
	title, sky, canvas:              rl.RenderTexture2D,
	sounds:                          [Cue]rl.Sound,
	stream:                          rl.AudioStream,
	seq:                             Sequencer,
}

main :: proc() {
	session: Session
	open_session(&session)
	defer close_session(&session)
	for !session.quit && !rl.WindowShouldClose() {frame(&session)}
}

open_session :: proc(s: ^Session) {
	when WEB {
		rl.InitWindow(WIDTH, HEIGHT, "Nova Raid")
	} else {
		rl.SetConfigFlags({.WINDOW_RESIZABLE})
		rl.InitWindow(WIDTH * 3, HEIGHT * 3, "Nova Raid")
		rl.SetWindowMinSize(WIDTH, HEIGHT)
		rl.SetTargetFPS(60)
	}
	rl.SetExitKey(.KEY_NULL)
	s.atlas = make_fleet()
	s.title = make_sky(true)
	s.sky = make_sky(false)
	s.canvas = rl.LoadRenderTexture(WIDTH, HEIGHT)
	rl.InitAudioDevice()
	s.audio = rl.IsAudioDeviceReady()
	if s.audio {
		rl.SetAudioStreamBufferSizeDefault(MUSIC_BUFFER)
		s.stream = rl.LoadAudioStream(MUSIC_RATE, 16, 1)
		for &sound, cue in s.sounds {sound = make_sound(cue)}
	}
	s.muted = !s.audio
	s.board = load_scores()
	s.game.best = s.board[0].score
}

save_current_run :: proc(s: ^Session) {
	if s.game.mode == .Playing || s.game.mode == .Paused || s.game.mode == .Cleared {
		record_run(&s.board, &s.game)
	}
}

close_session :: proc(s: ^Session) {
	save_current_run(s)
	if s.audio {
		if rl.IsAudioStreamValid(s.stream) {rl.UnloadAudioStream(s.stream)}
		for sound in s.sounds {rl.UnloadSound(sound)}
		rl.CloseAudioDevice()
	}
	rl.UnloadRenderTexture(s.canvas)
	rl.UnloadRenderTexture(s.sky)
	rl.UnloadRenderTexture(s.title)
	rl.UnloadTexture(s.atlas)
	rl.CloseWindow()
}

frame :: proc(s: ^Session) {
	defer free_all(context.temp_allocator)
	when !WEB {if rl.IsKeyPressed(.F11) {rl.ToggleBorderlessWindowed()}}
	if rl.IsKeyPressed(.M) && s.audio {s.muted = !s.muted}
	back := rl.IsKeyPressed(.ESCAPE)
	if s.game.mode == .Title {
		when !WEB {if back && !s.show_scores {s.quit = true; return}}
		if back && s.show_scores || rl.IsKeyPressed(.H) {s.show_scores = !s.show_scores}
	}
	w, h := f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())
	scale := min(w / WIDTH, h / HEIGHT)
	if scale <= 0 {return}
	x, y := (w - WIDTH * scale) / 2, (h - HEIGHT * scale) / 2
	mx := (f32(rl.GetMouseX()) - x) / scale
	my := (f32(rl.GetMouseY()) - y) / scale
	button_y: f32 = s.game.mode == .Title ? 141 : 151
	hover :=
		!s.show_scores &&
		(s.game.mode == .Title || s.game.mode == .Paused || s.game.mode == .Over) &&
		abs(mx - WIDTH / 2) < 85 &&
		my >= button_y &&
		my < button_y + 32
	rl.SetMouseCursor(hover ? .POINTING_HAND : .DEFAULT)
	input := Input {
		start = rl.IsKeyPressed(
			.ENTER,
		) || rl.IsKeyPressed(.SPACE) || hover && rl.IsMouseButtonPressed(.LEFT),
		fire  = rl.IsKeyDown(.SPACE) || rl.IsKeyDown(.Z),
		pause = rl.IsKeyPressed(.P) || s.game.mode == .Playing && !rl.IsWindowFocused(),
		back  = back,
	}
	if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT) {input.move -= 1}
	if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) {input.move += 1}
	dt := min(rl.GetFrameTime(), 1.0 / 30)
	s.t += dt
	previous := s.game.mode
	if !s.show_scores {update(&s.game, input, dt)}
	if previous == .Playing && s.game.mode == .Over ||
	   previous == .Paused && s.game.mode == .Title {record_run(&s.board, &s.game)}
	if .Launch in s.game.cues {s.seq = {}}
	if s.audio {stream_music(s.stream, &s.seq, &s.game, s.muted)}
	if !s.muted {for cue in s.game.cues {rl.PlaySound(s.sounds[cue])}}

	rl.BeginTextureMode(s.canvas)
	src := rl.Rectangle{0, 0, WIDTH, -HEIGHT}
	if s.show_scores {
		rl.DrawTextureRec(s.sky.texture, src, {}, rl.WHITE)
		draw_scores(s.board)
	} else if s.game.mode == .Title {
		rl.DrawTextureRec(s.title.texture, src, {}, rl.WHITE)
		menu(s.atlas, s.t, hover, s.muted)
	} else {
		rl.DrawTextureRec(s.sky.texture, src, {}, rl.WHITE)
		playfield(&s.game, s.atlas, hover, s.muted, s.t)
	}
	rl.EndTextureMode()
	rl.BeginDrawing()
	rl.ClearBackground(rgb(0x050419))
	rl.DrawTexturePro(
		s.canvas.texture,
		src,
		{x, y, WIDTH * scale, HEIGHT * scale},
		{},
		0,
		rl.WHITE,
	)
	rl.EndDrawing()
}
