import day09
import gleam/list

const inputs = [
  #(
    "...#..
......
F...F.
L..7..
......
...#..
",
    "290521",
  ),
  #(
    "...
.#.
...",
    "50104",
  ),
  #(
    "..........
.|.F..|...
..|....-..
...L.F-..J
L...#...-.
.....-...|
..7#L..|..
|.........
..||..-.-.
..........",
    "1853455",
  ),
]

pub fn part1_example_test() {
  inputs
  |> list.each(fn(a) {
    let #(input, answer) = a
    assert day09.part1(input) == answer
  })
}

const part2_inputs = [
  #(
    "...#..
......
F...F.
L..7..
......
...#..
",
    "662985",
  ),
  #(
    "...
.#.
...",
    "50104",
  ),
  #(
    "..........
.|.F..|...
..|....-..
...L.F-..J
L...#...-.
.....-...|
..7#L..|..
|.........
..||..-.-.
..........",
    "2663193",
  ),
]

pub fn part2_example_test() {
  part2_inputs
  |> list.each(fn(a) {
    let #(input, answer) = a
    assert day09.part2(input) == answer
  })
}
