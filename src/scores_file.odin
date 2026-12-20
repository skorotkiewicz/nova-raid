#+build !freestanding
package main

import "core:fmt"
import "core:os"

score_dir :: proc() -> string {
	root, err := os.user_data_dir(context.temp_allocator)
	if err != nil || root == "" {return ""}
	return fmt.tprintf("%s/nova-raid", root)
}

load_scores :: proc() -> Board {
	dir := score_dir()
	if dir == "" {return {}}
	data, err := os.read_entire_file(fmt.tprintf("%s/scores.txt", dir), context.temp_allocator)
	if err != nil {return {}}
	return parse_scores(string(data))
}

save_scores :: proc(board: Board) -> bool {
	dir := score_dir()
	if !os.exists(dir) && os.make_directory_all(dir) != nil {return false}
	// if dir == "" || os.make_directory_all(dir) != nil {return false}
	buf: [512]byte
	n := 0
	for r in board {
		if r.score == 0 {break}
		n += len(fmt.bprintf(buf[n:], "%d %d\n", r.score, r.wave))
	}
	path := fmt.tprintf("%s/scores.txt", dir)
	tmp := fmt.tprintf("%s.tmp", path)
	if os.write_entire_file(tmp, buf[:n]) != nil {return false}
	return os.rename(tmp, path) == nil
}
