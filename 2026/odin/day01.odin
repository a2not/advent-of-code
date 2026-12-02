package main

import "core:fmt"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:testing"

DAY :: "01"

// Your puzzle input, gitignored. `or_else` keeps this file
// compiling before the input has been saved.
INPUT :: #load("day01_input.txt", string) or_else ""

// Paste the example from the puzzle description here.
EXAMPLE :: `57
57
55
57
76
78
57
45
43
78
43
76
43
78
57
45
57
76
43
43
76`

Entry :: struct {
	id:    int,
	count: int,
}

main :: proc() {
	fmt.printfln("day %s part 1: %v", DAY, part1(INPUT))
	fmt.printfln("day %s part 2: %v", DAY, part2(INPUT))
}

// part1 multiplies the three IDs that appear most often.
part1 :: proc(input: string) -> int {
	return product_of_common(input, 3, true)
}

// part2 multiplies the three IDs that appear least often.
part2 :: proc(input: string) -> int {
	return product_of_common(input, 3, false)
}

// product_of_common counts how often each ID appears and multiplies the IDs
// with the n highest (or lowest) counts.
product_of_common :: proc(input: string, n: int, most: bool) -> int {
	entries := count_ids(input)
	defer delete(entries)

	if len(entries) < n {
		return 0
	}

	if most {
		slice.sort_by(entries[:], less_most_common)
	} else {
		slice.sort_by(entries[:], less_least_common)
	}

	product := 1
	for i in 0 ..< n {
		product *= entries[i].id
	}
	return product
}

// count_ids builds one entry per distinct ID. Ties are broken by ID so the
// result does not depend on map iteration order.
count_ids :: proc(input: string) -> [dynamic]Entry {
	counts := make(map[int]int)
	defer delete(counts)

	rest := input
	for raw in strings.split_lines_iterator(&rest) {
		line := strings.trim_space(raw)
		if len(line) == 0 {
			continue
		}
		id, ok := strconv.parse_int(line)
		if !ok {
			continue
		}
		counts[id] += 1
	}

	entries := make([dynamic]Entry, 0, len(counts))
	for id, count in counts {
		append(&entries, Entry{id = id, count = count})
	}
	return entries
}

less_most_common :: proc(a, b: Entry) -> bool {
	if a.count != b.count {
		return a.count > b.count
	}
	return a.id < b.id
}

less_least_common :: proc(a, b: Entry) -> bool {
	if a.count != b.count {
		return a.count < b.count
	}
	return a.id < b.id
}

@(test)
test_part1_example :: proc(t: ^testing.T) {
	testing.expect_value(t, part1(EXAMPLE), 186276)
}

@(test)
test_part2_example :: proc(t: ^testing.T) {
	testing.expect_value(t, part2(EXAMPLE), 193050)
}
