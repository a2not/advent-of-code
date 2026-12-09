# Advent of Code 2026 — Gleam

One module per day: `src/day01.gleam`, `src/day02.gleam`, …

## Files

- `src/dayNN.gleam` — the day's solution: `part1`, `part2`, and `main`.
- `test/dayNN_test.gleam` — the example tests for the day.
- `dayNN_input.txt` — your puzzle input, gitignored. Save it in this directory.

Input is read at runtime with `simplifile`. A missing input file yields an empty
input, so a day still builds before you have downloaded its input.

## Run

From this directory:

```sh
gleam run -m day01
gleam test
```

`gleam test` runs `test/aoc_test.gleam`, which uses gleeunit to discover every
`*_test` function under `test/`.

Day 07 part 2 shells out to `z3`, so the `z3` executable must be on `PATH`.

## Solving a day

1. Save your input as `dayNN_input.txt`.
2. Paste the example from the puzzle description into `test/dayNN_test.gleam`.
3. Implement `part1` and `part2`, then update the expected values in the tests.

To start a new day, copy `src/day01.gleam` to `src/dayNN.gleam`, copy
`test/day01_test.gleam` to `test/dayNN_test.gleam`, and update `day`,
`input_file`, the example, and the expected values.
