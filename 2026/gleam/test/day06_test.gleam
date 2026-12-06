import day06
import gleam/dict
import gleam/int
import gleam/list
import gleam/string

// 4--9--2
// |  |  |
// 1--6--5
// |  |  |
// 3--8--7
const input = "7-8
6-9,8
1-4,6
5-7,6,2
9-2,4
3-1
8-3
"

pub fn part1_example_test() {
  assert day06.part1(input) == 6
}

pub fn part2_example_test() {
  let fixed =
    dict.from_list([
      #(1, #(11, 20)),
      #(2, #(10, 22)),
      #(3, #(12, 20)),
    ])
  let answer =
    fixed
    |> dict.merge(
      dict.from_list([
        #(4, #(10, 20)),
        #(9, #(10, 21)),
        #(6, #(11, 21)),
        #(5, #(11, 22)),
        #(8, #(12, 21)),
        #(7, #(12, 22)),
      ]),
    )

  answer
  |> dict.each(fn(node, coordinate) {
    let #(x, y) = coordinate
    let want =
      [x, y]
      |> list.map(fn(x) { int.to_string(x) })
      |> string.join(",")

    assert day06.part2(input, fixed, node) == want
  })
}
