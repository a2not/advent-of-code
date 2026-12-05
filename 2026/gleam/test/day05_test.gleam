import day05

const input = "[9] [*9] [/2] [1->9] [oct] [bksp]"

pub fn part1_example_test() {
  assert day05.part1(input) == 4268
}

pub fn part2_example_test() {
  assert day05.part2(input) == 35_332_647
}
