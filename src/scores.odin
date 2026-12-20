package main

import "core:fmt"
import "core:os"
import "core:strconv"
import "core:strings"

Record :: struct {
	score, wave: int,
}
Board :: [10]Record

rank_score :: proc(board: ^Board, record: Record) -> bool {
	for other, i in board {
		if record.score > other.score || record.score == other.score && record.wave > other.wave {
			for j := len(board) - 1; j > i; j -= 1 {board[j] = board[j - 1]}
			board[i] = record
			return true
		}
	}
	return false
}

parse_scores :: proc(data: string) -> (board: Board) {
	rest := data
	for line in strings.split_lines_iterator(&rest) {
		fields := line
		a, _ := strings.fields_iterator(&fields)
		b, _ := strings.fields_iterator(&fields)
		s, ok_s := strconv.parse_int(a, 10)
		w, ok_w := strconv.parse_int(b, 10)
		if ok_s &&
		   ok_w &&
		   s > 0 &&
		   s < 1000000000 &&
		   w > 0 &&
		   w < 100000 {rank_score(&board, {s, w})}
	}
	return
}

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

record_run :: proc(board: ^Board, g: ^Game) {
	if g.score == 0 || !rank_score(board, {g.score, g.wave}) {return}
	if !save_scores(board^) {fmt.eprintln("Nova Raid: could not save high scores")}
}

draw_scores :: proc(board: Board) {
	box(84, 13, 264, 244, INK, 225)
	center(25, "HIGH SCORES", GOLD, 3)
	text(119, 61, "RANK", CYAN); text(193, 61, "SCORE", CYAN); text(280, 61, "WAVE", CYAN)
	box(119, 74, 185, 1, 0x684494)
	for r, i in board {
		y := 84 + 14 * i
		c := i == 0 ? GOLD : (i < 3 ? WHITE : LILAC)
		text(124, y, fmt.tprintf("%02d", i + 1), c)
		if r.score == 0 {box(198, y + 3, 18, 1, 0x684494); continue}
		text(190, y, fmt.tprintf("%06d", r.score), c)
		text(285, y, fmt.tprintf("%02d", r.wave), c)
	}
	center(235, "ESC TO TITLE", PINK)
}
