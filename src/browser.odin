#+build freestanding
package main

import "base:runtime"
import "core:fmt"
import "core:mem"

foreign import browser "env.o"
foreign browser {
	read_scores :: proc "c" (dst: rawptr, capacity: i32) -> i32 ---
	write_scores :: proc "c" (src: rawptr, count: i32) -> i32 ---
}

load_scores :: proc() -> Board {
	buf: [512]byte
	n := read_scores(&buf, len(buf))
	return parse_scores(string(buf[:n]))
}

save_scores :: proc(board: Board) -> bool {
	buf: [512]byte
	n := 0
	for r in board {
		if r.score == 0 {break}
		n += len(fmt.bprintf(buf[n:], "%d %d\n", r.score, r.wave))
	}
	return write_scores(&buf, i32(n)) != 0
}

// Emscripten owns the heap. Keep Odin's scratch allocations in a fixed arena.
web_session: Session
web_context: runtime.Context
scratch: mem.Arena
scratch_bytes: [256 * 1024]byte

@(export)
web_start :: proc "c" () {
	context = runtime.default_context()
	mem.arena_init(&scratch, scratch_bytes[:])
	context.temp_allocator = mem.arena_allocator(&scratch)
	web_context = context
	runtime._startup_runtime()
	open_session(&web_session)
}

@(export)
web_frame :: proc "c" () {
	context = web_context
	frame(&web_session)
}

@(export)
web_leave :: proc "c" () {
	context = web_context
	save_current_run(&web_session)
}
