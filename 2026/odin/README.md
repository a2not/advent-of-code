# Advent of Code 2026 — Odin

One self-contained program per day: `day01.odin`, `day02.odin`, …

## Files

- `dayNN.odin` — the day's solution: `part1`, `part2`, `main`, and `@(test)` procs.
- `dayNN_input.txt` — your puzzle input, gitignored. Save it next to the source file.

`INPUT` is read at compile time with `#load("dayNN_input.txt", string) or_else ""`,
so a day still builds before you have downloaded its input.

## Run

From this directory:

```sh
odin run day01.odin -file
odin test day01.odin -file
```

`odin run` leaves the executable here; `dayNN` binaries are gitignored.

## Solving a day

1. Save your input as `dayNN_input.txt`.
2. Paste the example from the puzzle description into `EXAMPLE`.
3. Implement `part1` and `part2`, then update the expected values in the tests.

To start a new day, copy `day01.odin` to `dayNN.odin` and update `DAY` and the
`dayNN_input.txt` name in `INPUT`.

## Layout

Odin compiles one `main` per program, so each day is built on its own with
`-file`. If several days later need shared helpers, add a file such as
`aoc.odin` and pass both files to the compiler:
`odin run day07.odin aoc.odin -file`.
