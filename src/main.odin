package main

import rl "vendor:raylib"

main :: proc() {
	rl.SetConfigFlags({.WINDOW_RESIZABLE})
	rl.InitWindow(WIDTH * 3, HEIGHT * 3, "Nova Raid")
	defer rl.CloseWindow()
	rl.SetWindowMinSize(WIDTH, HEIGHT)
	rl.SetExitKey(.KEY_NULL)
	rl.SetTargetFPS(60)
	atlas := make_fleet()
	defer rl.UnloadTexture(atlas)
	title := make_sky(true)
	sky := make_sky(false)
	canvas := rl.LoadRenderTexture(WIDTH, HEIGHT)
	defer rl.UnloadRenderTexture(title)
	defer rl.UnloadRenderTexture(sky)
	defer rl.UnloadRenderTexture(canvas)

	rl.InitAudioDevice()
	audio := rl.IsAudioDeviceReady()
	sounds: [Cue]rl.Sound
	stream: rl.AudioStream
	seq: Sequencer
	if audio {
		rl.SetAudioStreamBufferSizeDefault(MUSIC_BUFFER)
		stream = rl.LoadAudioStream(MUSIC_RATE, 16, 1)
		for &sound, cue in sounds {sound = make_sound(cue)}
	}
	defer {
		if audio {
			if rl.IsAudioStreamValid(stream) {rl.UnloadAudioStream(stream)}
			for sound in sounds {rl.UnloadSound(sound)}
			rl.CloseAudioDevice()
		}
	}

	board := load_scores()
	show_scores := false
	game := Game {
		best = board[0].score,
	}
	defer {
		if game.mode == .Playing ||
		   game.mode == .Paused ||
		   game.mode == .Cleared {record_run(&board, &game)}
	}
	muted := !audio
	t: f32
	for !rl.WindowShouldClose() {
		defer free_all(context.temp_allocator)
		if rl.IsKeyPressed(.F11) {rl.ToggleBorderlessWindowed()}
		if rl.IsKeyPressed(.M) && audio {muted = !muted}
		back := rl.IsKeyPressed(.ESCAPE)
		if game.mode == .Title {
			if back && !show_scores {break}
			if back || rl.IsKeyPressed(.H) {show_scores = !show_scores}
		}
		w, h := f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())
		scale := min(w / WIDTH, h / HEIGHT)
		if scale <= 0 {continue}
		x, y := (w - WIDTH * scale) / 2, (h - HEIGHT * scale) / 2
		mx := (f32(rl.GetMouseX()) - x) / scale
		my := (f32(rl.GetMouseY()) - y) / scale
		button_y: f32 = game.mode == .Title ? 141 : 151
		hover :=
			!show_scores &&
			(game.mode == .Title || game.mode == .Paused || game.mode == .Over) &&
			abs(mx - WIDTH / 2) < 85 &&
			my >= button_y &&
			my < button_y + 32
		rl.SetMouseCursor(hover ? .POINTING_HAND : .DEFAULT)
		input := Input {
			start = rl.IsKeyPressed(
				.ENTER,
			) || rl.IsKeyPressed(.SPACE) || hover && rl.IsMouseButtonPressed(.LEFT),
			fire  = rl.IsKeyDown(.SPACE) || rl.IsKeyDown(.Z),
			pause = rl.IsKeyPressed(.P) || game.mode == .Playing && !rl.IsWindowFocused(),
			back  = back,
		}
		if rl.IsKeyDown(.A) || rl.IsKeyDown(.LEFT) {input.move -= 1}
		if rl.IsKeyDown(.D) || rl.IsKeyDown(.RIGHT) {input.move += 1}
		dt := min(rl.GetFrameTime(), 1.0 / 30)
		t += dt
		previous := game.mode
		if !show_scores {update(&game, input, dt)}
		if previous == .Playing && game.mode == .Over ||
		   previous == .Paused && game.mode == .Title {record_run(&board, &game)}
		if .Launch in game.cues {seq = {}}
		if audio {stream_music(stream, &seq, &game, muted)}
		if !muted {for cue in game.cues {rl.PlaySound(sounds[cue])}}

		rl.BeginTextureMode(canvas)
		src := rl.Rectangle{0, 0, WIDTH, -HEIGHT}
		if show_scores {
			rl.DrawTextureRec(sky.texture, src, {}, rl.WHITE)
			draw_scores(board)
		} else if game.mode == .Title {
			rl.DrawTextureRec(title.texture, src, {}, rl.WHITE)
			menu(atlas, t, hover, muted)
		} else {
			rl.DrawTextureRec(sky.texture, src, {}, rl.WHITE)
			playfield(&game, atlas, hover, muted, t)
		}
		rl.EndTextureMode()
		rl.BeginDrawing()
		rl.ClearBackground(rgb(0x050419))
		rl.DrawTexturePro(
			canvas.texture,
			src,
			{x, y, WIDTH * scale, HEIGHT * scale},
			{},
			0,
			rl.WHITE,
		)
		rl.EndDrawing()
	}
}
